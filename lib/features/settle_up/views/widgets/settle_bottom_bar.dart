import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../expenses/utils/date_labels.dart';

/// Date chip and the labelled Save button. Sits above the keyboard (the
/// screen puts it at the bottom of a Column that resizes with the keyboard).
class SettleBottomBar extends StatelessWidget {
  const SettleBottomBar({
    super.key,
    required this.date,
    required this.canSave,
    required this.isSaving,
    required this.onPickDate,
    required this.onSave,
  });

  final DateTime date;
  final bool canSave;
  final bool isSaving;
  final VoidCallback onPickDate;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              ActionChip(
                avatar: const Icon(LucideIcons.calendar, size: 18),
                label: Text(relativeDateLabel(date)),
                onPressed: onPickDate,
              ),
              const Spacer(),
              FilledButton(
                onPressed: (canSave && !isSaving) ? onSave : null,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                ),
                child: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
