import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/detection_result.dart';

/// Contrat d'analyse d'image par un modèle de détection.
abstract interface class DamageDetector {
  double get lastMaxConfidence;
  Future<void> initialize();
  Future<List<DetectionResult>> detect(
    CameraImage image, {
    int sensorOrientation = 0,
  });
  void dispose();
}

/// Détecteur YOLOv8 exécuté localement via TensorFlow Lite dans un Isolate.
class TfliteDamageDetector implements DamageDetector {
  TfliteDamageDetector({
    this.modelAssetPath = 'assets/models/best.tflite',
    this.confidenceThreshold = 0.4,
    this.iouThreshold = 0.45,
    this.labels = const [
      'Fissure longitudinale',
      'Fissure transversale',
      'Fissure en faïençage',
      'Autre dommage',
      'Nid-de-poule',
    ],
  });

  final String modelAssetPath;
  final double confidenceThreshold;
  final double iouThreshold;
  final List<String> labels;

  Interpreter? _interpreter;
  int _inputSize = 640;
  List<int> _outputShape = const [1, 9, 8400];
  double _lastMaxConfidence = 0.0;

  @override
  double get lastMaxConfidence => _lastMaxConfidence;

  @override
  Future<void> initialize() async {
    if (_interpreter != null) return;
    final options = InterpreterOptions()..threads = 2;
    final interpreter = await Interpreter.fromAsset(
      modelAssetPath,
      options: options,
    );
    final inputShape = interpreter.getInputTensor(0).shape;
    if (inputShape.length >= 3) {
      _inputSize = inputShape[1];
    }
    _outputShape = interpreter.getOutputTensor(0).shape;
    _interpreter = interpreter;
  }

  @override
  Future<List<DetectionResult>> detect(
    CameraImage image, {
    int sensorOrientation = 0,
  }) async {
    final interpreter = _interpreter;
    if (interpreter == null) return const [];

    final address = interpreter.address;
    final inputSize = _inputSize;
    final outputShape = List<int>.from(_outputShape);
    final confThreshold = confidenceThreshold;
    final iouThresh = iouThreshold;
    final labelList = List<String>.from(labels);

    final isBgra = image.format.group == ImageFormatGroup.bgra8888;
    final width = image.width;
    final height = image.height;
    final planes = image.planes
        .map(
          (p) => _PlaneData(
            bytes: Uint8List.fromList(p.bytes),
            bytesPerRow: p.bytesPerRow,
            bytesPerPixel: p.bytesPerPixel ?? 1,
          ),
        )
        .toList(growable: false);

    final rawOutput = await Isolate.run(
      () => _runInferenceInIsolate(
        interpreterAddress: address,
        inputSize: inputSize,
        outputShape: outputShape,
        width: width,
        height: height,
        isBgra: isBgra,
        planes: planes,
        sensorOrientation: sensorOrientation,
        confidenceThreshold: confThreshold,
        iouThreshold: iouThresh,
      ),
    );

    _lastMaxConfidence = rawOutput.maxConfidence;

    return rawOutput.boxes
        .map(
          (b) => DetectionResult(
            boundingBox: Rect.fromLTRB(b.left, b.top, b.right, b.bottom),
            label: b.classIndex < labelList.length
                ? labelList[b.classIndex]
                : 'Classe ${b.classIndex}',
            confidence: b.confidence,
          ),
        )
        .toList(growable: false);
  }

  @override
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}

class _PlaneData {
  const _PlaneData({
    required this.bytes,
    required this.bytesPerRow,
    required this.bytesPerPixel,
  });

  final Uint8List bytes;
  final int bytesPerRow;
  final int bytesPerPixel;
}

class _RawBox {
  const _RawBox({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    required this.classIndex,
    required this.confidence,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;
  final int classIndex;
  final double confidence;
}

class _IsolateOutput {
  const _IsolateOutput({required this.boxes, required this.maxConfidence});

  final List<_RawBox> boxes;
  final double maxConfidence;
}

_IsolateOutput _runInferenceInIsolate({
  required int interpreterAddress,
  required int inputSize,
  required List<int> outputShape,
  required int width,
  required int height,
  required bool isBgra,
  required List<_PlaneData> planes,
  required int sensorOrientation,
  required double confidenceThreshold,
  required double iouThreshold,
}) {
  final inputBuffer = _preprocess(
    width: width,
    height: height,
    isBgra: isBgra,
    planes: planes,
    targetSize: inputSize,
    sensorOrientation: sensorOrientation,
  );

  final outputSize = outputShape.fold<int>(1, (a, b) => a * b);
  final outputBuffer = Float32List(outputSize);
  final output = outputBuffer.reshape(outputShape);

  final interpreter = Interpreter.fromAddress(interpreterAddress);
  interpreter.run(
    inputBuffer.reshape([1, inputSize, inputSize, 3]),
    output,
  );

  return _postprocess(
    output: output,
    shape: outputShape,
    inputSize: inputSize,
    confidenceThreshold: confidenceThreshold,
    iouThreshold: iouThreshold,
  );
}

Float32List _preprocess({
  required int width,
  required int height,
  required bool isBgra,
  required List<_PlaneData> planes,
  required int targetSize,
  required int sensorOrientation,
}) {
  final buffer = Float32List(targetSize * targetSize * 3);
  final rotated = sensorOrientation == 90 || sensorOrientation == 270;
  final uprightW = rotated ? height : width;
  final uprightH = rotated ? width : height;

  int mapX(int ux, int uy) {
    switch (sensorOrientation) {
      case 90:
        return uy;
      case 180:
        return width - 1 - ux;
      case 270:
        return width - 1 - uy;
      default:
        return ux;
    }
  }

  int mapY(int ux, int uy) {
    switch (sensorOrientation) {
      case 90:
        return height - 1 - ux;
      case 180:
        return height - 1 - uy;
      case 270:
        return ux;
      default:
        return uy;
    }
  }

  if (isBgra) {
    final plane = planes.first;
    final bytes = plane.bytes;
    final rowStride = plane.bytesPerRow;

    var idx = 0;
    for (var y = 0; y < targetSize; y++) {
      final uy = (y * uprightH ~/ targetSize).clamp(0, uprightH - 1);
      for (var x = 0; x < targetSize; x++) {
        final ux = (x * uprightW ~/ targetSize).clamp(0, uprightW - 1);
        final sx = mapX(ux, uy).clamp(0, width - 1);
        final sy = mapY(ux, uy).clamp(0, height - 1);
        final offset = sy * rowStride + sx * 4;
        buffer[idx++] = bytes[offset + 2] / 255.0;
        buffer[idx++] = bytes[offset + 1] / 255.0;
        buffer[idx++] = bytes[offset] / 255.0;
      }
    }
    return buffer;
  }

  final yPlane = planes[0];
  final uPlane = planes[1];
  final vPlane = planes[2];
  final yBytes = yPlane.bytes;
  final uBytes = uPlane.bytes;
  final vBytes = vPlane.bytes;
  final uvPixelStride = uPlane.bytesPerPixel;

  var idx = 0;
  for (var y = 0; y < targetSize; y++) {
    final uy = (y * uprightH ~/ targetSize).clamp(0, uprightH - 1);
    for (var x = 0; x < targetSize; x++) {
      final ux = (x * uprightW ~/ targetSize).clamp(0, uprightW - 1);
      final sx = mapX(ux, uy).clamp(0, width - 1);
      final sy = mapY(ux, uy).clamp(0, height - 1);
      final yValue = yBytes[sy * yPlane.bytesPerRow + sx];
      final uvIndex =
          (sy >> 1) * uPlane.bytesPerRow + (sx >> 1) * uvPixelStride;
      final uValue = uBytes[uvIndex] - 128;
      final vValue = vBytes[uvIndex] - 128;

      final r = (yValue + 1.370705 * vValue).clamp(0, 255);
      final g = (yValue - 0.337633 * uValue - 0.698001 * vValue).clamp(0, 255);
      final b = (yValue + 1.732446 * uValue).clamp(0, 255);

      buffer[idx++] = r / 255.0;
      buffer[idx++] = g / 255.0;
      buffer[idx++] = b / 255.0;
    }
  }
  return buffer;
}

_IsolateOutput _postprocess({
  required List<dynamic> output,
  required List<int> shape,
  required int inputSize,
  required double confidenceThreshold,
  required double iouThreshold,
}) {
  if (shape.length != 3) {
    return const _IsolateOutput(boxes: [], maxConfidence: 0.0);
  }

  final dim1 = shape[1];
  final dim2 = shape[2];
  final channelsFirst = dim1 < dim2;
  final numChannels = channelsFirst ? dim1 : dim2;
  final numBoxes = channelsFirst ? dim2 : dim1;
  final numClasses = numChannels - 4;
  if (numClasses <= 0) {
    return const _IsolateOutput(boxes: [], maxConfidence: 0.0);
  }

  final batch = output[0] as List<dynamic>;

  double readValue(int boxIdx, int channelIdx) {
    final row = channelsFirst
        ? batch[channelIdx] as List<dynamic>
        : batch[boxIdx] as List<dynamic>;
    final val = channelsFirst ? row[boxIdx] : row[channelIdx];
    return (val as num).toDouble();
  }

  var maxConfidence = 0.0;
  final candidates = <_RawBox>[];
  for (var i = 0; i < numBoxes; i++) {
    var bestClass = -1;
    var bestScore = 0.0;
    for (var c = 0; c < numClasses; c++) {
      final score = readValue(i, 4 + c);
      if (score > bestScore) {
        bestScore = score;
        bestClass = c;
      }
    }

    if (bestScore > maxConfidence) {
      maxConfidence = bestScore;
    }

    if (bestClass < 0 || bestScore < confidenceThreshold) continue;

    var cx = readValue(i, 0);
    var cy = readValue(i, 1);
    var w = readValue(i, 2);
    var h = readValue(i, 3);

    if (cx > 1.5 || cy > 1.5 || w > 1.5 || h > 1.5) {
      cx /= inputSize;
      cy /= inputSize;
      w /= inputSize;
      h /= inputSize;
    }

    final left = (cx - w / 2).clamp(0.0, 1.0);
    final top = (cy - h / 2).clamp(0.0, 1.0);
    final right = (cx + w / 2).clamp(0.0, 1.0);
    final bottom = (cy + h / 2).clamp(0.0, 1.0);
    if (right <= left || bottom <= top) continue;

    candidates.add(
      _RawBox(
        left: left,
        top: top,
        right: right,
        bottom: bottom,
        classIndex: bestClass,
        confidence: bestScore,
      ),
    );
  }

  return _IsolateOutput(
    boxes: _nonMaxSuppression(candidates, iouThreshold),
    maxConfidence: maxConfidence.clamp(0.0, 1.0),
  );
}

List<_RawBox> _nonMaxSuppression(List<_RawBox> boxes, double iouThreshold) {
  final sorted = List<_RawBox>.from(boxes)
    ..sort((a, b) => b.confidence.compareTo(a.confidence));
  final kept = <_RawBox>[];

  while (sorted.isNotEmpty) {
    final current = sorted.removeAt(0);
    kept.add(current);
    sorted.removeWhere((other) => _iou(current, other) > iouThreshold);
  }
  return kept;
}

double _iou(_RawBox a, _RawBox b) {
  final interLeft = math.max(a.left, b.left);
  final interTop = math.max(a.top, b.top);
  final interRight = math.min(a.right, b.right);
  final interBottom = math.min(a.bottom, b.bottom);
  final interW = math.max(0.0, interRight - interLeft);
  final interH = math.max(0.0, interBottom - interTop);
  final interArea = interW * interH;
  final unionArea =
      (a.right - a.left) * (a.bottom - a.top) +
      (b.right - b.left) * (b.bottom - b.top) -
      interArea;
  return unionArea <= 0 ? 0.0 : interArea / unionArea;
}
