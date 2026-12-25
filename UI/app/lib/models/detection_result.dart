import 'dart:ui';

/// Résultat d'une détection retournée par le modèle IA sur une image.
class DetectionResult {
  const DetectionResult({
    required this.boundingBox,
    required this.label,
    required this.confidence,
  });

  /// Rectangle normalisé dans `[0, 1]` par rapport à l'image analysée.
  final Rect boundingBox;

  /// Nom de la classe détectée.
  final String label;

  /// Score de confiance dans `[0, 1]`.
  final double confidence;
}
