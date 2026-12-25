import 'package:material_ui/material_ui.dart';

import '../models/detection_result.dart';
import '../theme/app_theme.dart';

/// Dessine les carrés/rectangles de détection par-dessus l'aperçu caméra.
class DetectionOverlay extends StatelessWidget {
  const DetectionOverlay({super.key, required this.detections});

  final List<DetectionResult> detections;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _DetectionPainter(detections),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _DetectionPainter extends CustomPainter {
  _DetectionPainter(this.detections);

  final List<DetectionResult> detections;

  @override
  void paint(Canvas canvas, Size size) {
    final boxPaint = Paint()
      ..color = AppColors.amber
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final labelBgPaint = Paint()..color = AppColors.amber;

    for (final detection in detections) {
      final rect = Rect.fromLTRB(
        detection.boundingBox.left * size.width,
        detection.boundingBox.top * size.height,
        detection.boundingBox.right * size.width,
        detection.boundingBox.bottom * size.height,
      );

      canvas.drawRect(rect, boxPaint);

      final percent = (detection.confidence * 100).round();
      final textPainter = TextPainter(
        text: TextSpan(
          text: '${detection.label} $percent%',
          style: const TextStyle(
            color: Colors.black,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final labelTop = (rect.top - textPainter.height - 6)
          .clamp(0.0, size.height - textPainter.height - 6);
      final labelRect = Rect.fromLTWH(
        rect.left,
        labelTop,
        textPainter.width + 10,
        textPainter.height + 6,
      );

      canvas.drawRect(labelRect, labelBgPaint);
      textPainter.paint(canvas, Offset(labelRect.left + 5, labelRect.top + 3));
    }
  }

  @override
  bool shouldRepaint(_DetectionPainter oldDelegate) {
    return oldDelegate.detections != detections;
  }
}
