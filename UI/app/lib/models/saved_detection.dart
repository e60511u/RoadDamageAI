/// Dommage routier détecté et enregistré dans la base de données locale.
class SavedDetection {
  const SavedDetection({
    this.id,
    required this.label,
    required this.latitude,
    required this.longitude,
    required this.detectedAt,
  });

  final int? id;
  final String label;
  final double latitude;
  final double longitude;
  final DateTime detectedAt;

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'label': label,
      'latitude': latitude,
      'longitude': longitude,
      'detected_at': detectedAt.toIso8601String(),
    };
  }

  factory SavedDetection.fromMap(Map<String, Object?> map) {
    return SavedDetection(
      id: map['id'] as int?,
      label: map['label'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      detectedAt: DateTime.parse(map['detected_at'] as String),
    );
  }
}
