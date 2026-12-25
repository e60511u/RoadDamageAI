import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/saved_detection.dart';
import '../theme/damage_style.dart';

/// Résumé de fin de scan avec sélection manuelle et aperçu carte par point.
class ScanSummaryDialog extends StatefulWidget {
  const ScanSummaryDialog({super.key, required this.detections});

  final List<SavedDetection> detections;

  @override
  State<ScanSummaryDialog> createState() => _ScanSummaryDialogState();
}

class _ScanSummaryDialogState extends State<ScanSummaryDialog> {
  late final List<bool> _selected;

  @override
  void initState() {
    super.initState();
    _selected = List<bool>.filled(widget.detections.length, true);
  }

  String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}:'
        '${local.second.toString().padLeft(2, '0')}';
  }

  void _showMiniMap(SavedDetection detection) {
    final point = LatLng(detection.latitude, detection.longitude);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(detection.label),
        content: SizedBox(
          width: 280,
          height: 240,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: FlutterMap(
              options: MapOptions(
                initialCenter: point,
                initialZoom: 17,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.roaddamage.road_damage_ai',
                  maxNativeZoom: 19,
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: point,
                      width: 40,
                      height: 40,
                      alignment: Alignment.topCenter,
                      child: Icon(
                        Icons.location_on,
                        color: DamageStyle.colorFor(detection.label),
                        size: 36,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.detections.length;
    final selectedCount = _selected.where((v) => v).length;

    if (total == 0) {
      return AlertDialog(
        title: const Text('Résumé du scan'),
        content: const Text('Aucun dommage détecté pendant cette session.'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(const <SavedDetection>[]),
            child: const Text('Fermer'),
          ),
        ],
      );
    }

    return AlertDialog(
      title: Text('Résumé ($selectedCount/$total)'),
      content: SizedBox(
        width: double.maxFinite,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 340),
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: total,
            itemBuilder: (context, index) {
              final item = widget.detections[index];
              final color = DamageStyle.colorFor(item.label);
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Checkbox(
                  value: _selected[index],
                  onChanged: (checked) {
                    setState(() => _selected[index] = checked ?? false);
                  },
                ),
                title: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.label,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                subtitle: Text(_formatTime(item.detectedAt)),
                trailing: IconButton(
                  tooltip: 'Voir sur la carte',
                  icon: const Icon(Icons.map_outlined),
                  onPressed: () => _showMiniMap(item),
                ),
              );
            },
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(const <SavedDetection>[]),
          child: const Text('Ignorer'),
        ),
        FilledButton(
          onPressed: () {
            final validated = <SavedDetection>[
              for (var i = 0; i < total; i++)
                if (_selected[i]) widget.detections[i],
            ];
            Navigator.of(context).pop(validated);
          },
          child: const Text('Valider'),
        ),
      ],
    );
  }
}
