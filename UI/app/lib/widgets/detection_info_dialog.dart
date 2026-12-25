import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/saved_detection.dart';
import '../theme/damage_style.dart';

/// Popup d'information d'un point sur la carte, avec copie GPS et suppression.
class DetectionInfoDialog extends StatelessWidget {
  const DetectionInfoDialog({
    super.key,
    required this.detection,
    required this.onCopied,
  });

  final SavedDetection detection;
  final VoidCallback onCopied;

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year} à '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final coords =
        '${detection.latitude.toStringAsFixed(5)}, '
        '${detection.longitude.toStringAsFixed(5)}';
    final color = DamageStyle.colorFor(detection.label);

    return AlertDialog(
      title: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(detection.label)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Date : ${_formatDateTime(detection.detectedAt)}'),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: coords));
              onCopied();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              child: Row(
                children: [
                  const Icon(Icons.copy_rounded, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      coords,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      actions: [
        if (detection.id != null)
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}
