import 'package:material_ui/material_ui.dart';

import '../models/detection_filter.dart';
import '../theme/damage_style.dart';

/// Panneau de filtres par type de dommage et par date.
class FilterBottomSheet extends StatefulWidget {
  const FilterBottomSheet({super.key, required this.initialFilter});

  final DetectionFilter initialFilter;

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late Set<String> _selectedLabels;
  late DateFilterMode _dateMode;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedLabels = Set<String>.from(widget.initialFilter.selectedLabels);
    _dateMode = widget.initialFilter.dateMode;
    _selectedDate = widget.initialFilter.date;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedDate = picked);
  }

  void _reset() {
    setState(() {
      _selectedLabels = DamageStyle.allLabels.toSet();
      _dateMode = DateFilterMode.all;
      _selectedDate = null;
    });
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Filtres',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  TextButton(
                    onPressed: _reset,
                    child: const Text('Réinitialiser'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Type de dommage',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              ...DamageStyle.allLabels.map(
                (label) => CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: _selectedLabels.contains(label),
                  onChanged: (checked) {
                    setState(() {
                      if (checked == true) {
                        _selectedLabels.add(label);
                      } else {
                        _selectedLabels.remove(label);
                      }
                    });
                  },
                  title: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: DamageStyle.colorFor(label),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(label),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Date',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              SegmentedButton<DateFilterMode>(
                segments: const [
                  ButtonSegment(
                    value: DateFilterMode.all,
                    label: Text('Toutes'),
                  ),
                  ButtonSegment(
                    value: DateFilterMode.after,
                    label: Text('Après le'),
                  ),
                  ButtonSegment(
                    value: DateFilterMode.before,
                    label: Text('Avant le'),
                  ),
                ],
                selected: {_dateMode},
                onSelectionChanged: (selection) {
                  setState(() {
                    _dateMode = selection.first;
                    if (_dateMode != DateFilterMode.all &&
                        _selectedDate == null) {
                      _selectedDate = DateTime.now();
                    }
                  });
                },
              ),
              if (_dateMode != DateFilterMode.all) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_rounded, size: 18),
                  label: Text(
                    _selectedDate == null
                        ? 'Choisir une date'
                        : _formatDate(_selectedDate!),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop(
                      DetectionFilter(
                        selectedLabels: _selectedLabels,
                        dateMode: _dateMode,
                        date: _selectedDate,
                      ),
                    );
                  },
                  child: const Text('Appliquer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
