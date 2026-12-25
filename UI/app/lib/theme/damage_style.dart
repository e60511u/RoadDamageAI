import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// Associe une couleur distincte à chaque type de dommage routier.
abstract final class DamageStyle {
  static const List<String> allLabels = [
    'Nid-de-poule',
    'Fissure longitudinale',
    'Fissure transversale',
    'Fissure en faïençage',
    'Autre dommage',
  ];

  static Color colorFor(String label) {
    final lower = label.toLowerCase();
    if (lower.contains('nid')) {
      return Colors.red;
    }
    if (lower.contains('faïençage') || lower.contains('faiencage')) {
      return const Color(0xFFEAB308);
    }
    if (lower.contains('fissure')) {
      return AppColors.orange;
    }
    return Colors.blueGrey;
  }
}
