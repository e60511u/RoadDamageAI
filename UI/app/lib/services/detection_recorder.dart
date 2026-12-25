import '../models/saved_detection.dart';
import 'detection_repository.dart';
import 'location_service.dart';

/// Enregistre en base locale les détections associées à la position GPS actuelle.
class DetectionRecorder {
  DetectionRecorder({
    required this.locationService,
    required this.detectionRepository,
  });

  final LocationService locationService;
  final DetectionRepository detectionRepository;

  Future<void> saveAll(List<SavedDetection> detections) async {
    for (final detection in detections) {
      await detectionRepository.save(detection);
    }
  }
}
