import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../models/detection_result.dart';
import '../models/saved_detection.dart';
import '../services/damage_detector.dart';
import '../services/detection_recorder.dart';
import '../services/detection_repository.dart';
import '../services/location_service.dart';
import '../services/settings_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/detection_overlay.dart';
import '../widgets/scan_summary_dialog.dart';

/// Écran de scan vidéo en direct avec détection IA et résumé de fin de session.
class CameraScreen extends StatefulWidget {
  const CameraScreen({
    super.key,
    this.detector,
    this.settingsRepository,
    this.detectionRecorder,
  });

  final DamageDetector? detector;
  final SettingsRepository? settingsRepository;
  final DetectionRecorder? detectionRecorder;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  late final DamageDetector _detector;
  late final SettingsRepository _settingsRepository;
  late final DetectionRecorder _detectionRecorder;

  CameraController? _controller;
  StreamSubscription<Position>? _positionSubscription;
  Position? _lastPosition;
  late Future<void> _initializeFuture;
  String? _errorMessage;
  bool _isFinishing = false;
  bool _isDetecting = false;
  int _sensorOrientation = 0;
  int _analysisFps = SharedPrefsSettingsRepository.defaultAnalysisFps;
  DateTime _lastAnalysisTime = DateTime.fromMillisecondsSinceEpoch(0);
  double _maxConfidence = 0.0;
  List<DetectionResult> _detections = const [];
  final List<SavedDetection> _sessionDetections = [];
  int _setupToken = 0;

  @override
  void initState() {
    super.initState();
    _detector = widget.detector ?? TfliteDamageDetector();
    _settingsRepository =
        widget.settingsRepository ?? SharedPrefsSettingsRepository();
    _detectionRecorder =
        widget.detectionRecorder ??
        DetectionRecorder(
          locationService: LocationService(),
          detectionRepository: SqliteDetectionRepository(),
        );

    WidgetsBinding.instance.addObserver(this);
    _startLocationTracking();
    _initializeFuture = _setupCameraAndModel();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _positionSubscription?.cancel();
    _stopStreamAndDisposeController();
    _detector.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      _setupToken++;
      _stopStreamAndDisposeController();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  Future<void> _startLocationTracking() async {
    try {
      final location = _detectionRecorder.locationService;
      final permission = await location.ensurePermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
      _lastPosition = await location.getCurrentPosition();
      _positionSubscription = location.positionStream().listen(
        (pos) => _lastPosition = pos,
        onError: (_) {},
      );
    } catch (_) {
      // Position GPS indisponible : les détections resteront affichées à l'écran.
    }
  }

  void _stopStreamAndDisposeController() {
    final controller = _controller;
    _controller = null;
    if (controller == null) return;
    if (controller.value.isStreamingImages) {
      unawaited(controller.stopImageStream().catchError((_) {}));
    }
    unawaited(controller.dispose());
  }

  void _initializeCamera() {
    _stopStreamAndDisposeController();

    final future = _setupCameraAndModel();
    setState(() {
      _errorMessage = null;
      _detections = const [];
      _initializeFuture = future;
    });
  }

  Future<void> _setupCameraAndModel() async {
    final token = ++_setupToken;

    try {
      _analysisFps = await _settingsRepository.getAnalysisFps();
      await _detector.initialize();
      if (!mounted || token != _setupToken) return;

      final cameras = await availableCameras();
      if (!mounted || token != _setupToken) return;

      if (cameras.isEmpty) {
        setState(
          () => _errorMessage =
              'Aucun appareil photo disponible sur cet appareil.',
        );
        return;
      }

      final backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      _sensorOrientation = backCamera.sensorOrientation;

      final controller = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      try {
        await controller.initialize();
      } catch (_) {
        await controller.dispose();
        rethrow;
      }

      if (!mounted || token != _setupToken) {
        await controller.dispose();
        return;
      }

      await controller.startImageStream(_onCameraImage);
      if (!mounted || token != _setupToken) {
        await controller.dispose();
        return;
      }

      setState(() => _controller = controller);
    } on CameraException catch (error) {
      if (!mounted || token != _setupToken) return;
      setState(() => _errorMessage = _cameraErrorMessage(error));
    } catch (_) {
      if (!mounted || token != _setupToken) return;
      setState(() => _errorMessage = 'Impossible d’ouvrir l’appareil photo.');
    }
  }

  Future<void> _onCameraImage(CameraImage image) async {
    if (!mounted || _isDetecting || _isFinishing) return;

    final intervalMs = (1000 / _analysisFps).round();
    final now = DateTime.now();
    if (now.difference(_lastAnalysisTime).inMilliseconds < intervalMs) {
      return;
    }

    _isDetecting = true;
    _lastAnalysisTime = now;

    try {
      final results = await _detector.detect(
        image,
        sensorOrientation: _sensorOrientation,
      );
      if (!mounted || _isFinishing) return;

      setState(() {
        _maxConfidence = _detector.lastMaxConfidence;
        _detections = results;
        final pos = _lastPosition;
        if (results.isNotEmpty && pos != null) {
          for (final detection in results) {
            _sessionDetections.add(
              SavedDetection(
                label: detection.label,
                latitude: pos.latitude,
                longitude: pos.longitude,
                detectedAt: now,
              ),
            );
          }
        }
      });
    } catch (_) {
      // Ignore les erreurs ponctuelles d'inférence sur une frame.
    } finally {
      _isDetecting = false;
    }
  }

  String _cameraErrorMessage(CameraException error) {
    switch (error.code) {
      case 'CameraAccessDenied':
      case 'CameraAccessDeniedWithoutPrompt':
      case 'CameraAccessRestricted':
        return 'L’accès à l’appareil photo est refusé. '
            'Autorisez-le dans les réglages du téléphone.';
      default:
        return 'Impossible d’ouvrir l’appareil photo (${error.code}).';
    }
  }

  Future<void> _finishScan() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);

    final controller = _controller;
    if (controller != null && controller.value.isStreamingImages) {
      try {
        await controller.stopImageStream();
      } catch (_) {}
    }

    if (!mounted) return;

    final validated = await showDialog<List<SavedDetection>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ScanSummaryDialog(detections: _sessionDetections),
    );

    final toSave = validated ?? const <SavedDetection>[];
    if (toSave.isNotEmpty) {
      try {
        await _detectionRecorder.saveAll(toSave);
      } catch (_) {}
    }

    if (!mounted) return;
    Navigator.of(context).pop(toSave.length);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            FutureBuilder<void>(
              future: _initializeFuture,
              builder: (context, snapshot) {
                if (_errorMessage != null) {
                  return _CameraError(
                    message: _errorMessage!,
                    onRetry: _initializeCamera,
                  );
                }

                final controller = _controller;
                if (snapshot.connectionState != ConnectionState.done ||
                    controller == null ||
                    !controller.value.isInitialized) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  );
                }

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: AspectRatio(
                        aspectRatio: 1 / controller.value.aspectRatio,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CameraPreview(controller),
                            DetectionOverlay(detections: _detections),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        height: 160,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.black54],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: Center(
                            child: FilledButton.icon(
                              onPressed: _isFinishing ? null : _finishScan,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.orange,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 28,
                                  vertical: 14,
                                ),
                              ),
                              icon: const Icon(Icons.stop_circle_outlined),
                              label: const Text(
                                'Terminer',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            Positioned(
              top: 0,
              left: 8,
              child: SafeArea(
                child: _CloseButton(
                  onPressed: () => Navigator.of(context).pop(0),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 12,
              child: SafeArea(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '${(_maxConfidence * 100).toStringAsFixed(1)}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.no_photography_outlined,
              color: Colors.white70,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 20),
            FilledButton.tonalIcon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black38,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Icon(Icons.close_rounded, color: Colors.white),
        ),
      ),
    );
  }
}
