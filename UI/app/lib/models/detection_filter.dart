import '../theme/damage_style.dart';
import 'saved_detection.dart';

enum DateFilterMode { all, before, after }

/// Critères de filtrage des détections affichées sur la carte.
class DetectionFilter {
  DetectionFilter({
    Set<String>? selectedLabels,
    this.dateMode = DateFilterMode.all,
    this.date,
  }) : selectedLabels = selectedLabels ?? DamageStyle.allLabels.toSet();

  final Set<String> selectedLabels;
  final DateFilterMode dateMode;
  final DateTime? date;

  bool matches(SavedDetection detection) {
    if (!selectedLabels.contains(detection.label)) {
      return false;
    }

    final filterDate = date;
    if (dateMode == DateFilterMode.all || filterDate == null) {
      return true;
    }

    final local = detection.detectedAt.toLocal();
    if (dateMode == DateFilterMode.after) {
      final startOfDay = DateTime(
        filterDate.year,
        filterDate.month,
        filterDate.day,
      );
      return !local.isBefore(startOfDay);
    }

    final endOfDay = DateTime(
      filterDate.year,
      filterDate.month,
      filterDate.day,
      23,
      59,
      59,
      999,
    );
    return !local.isAfter(endOfDay);
  }
}
