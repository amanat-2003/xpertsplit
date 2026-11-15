import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/utils/money.dart';
import '../../../expenses/utils/date_labels.dart';
import '../../../settle_up/models/settlement.dart';

/// One settlement row: who paid whom, the note and date, and the amount.
/// Neutral colour -- it resolves a debt, it isn't a new one. Read-only apart
/// from the Delete menu.
class SettlementTile extends StatelessWidget {
  const SettlementTile({
    super.key,
    required this.settlement,
    required this.meId,
    required this.nameOf,
    required this.onDelete,
  });

  final Settlement settlement;
  final String meId;
  final String Function(String personId) nameOf;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    String label(String id) => id == meId ? 'You' : nameOf(id);
    final fromYou = settlement.fromPersonId == meId;
    final toYou = settlement.toPersonId == meId;
    // "You paid Rahul" / "Rahul paid you" / "Rahul paid Priya" (not involving
    // you, which the app itself never creates).
    final title = fromYou
        ? 'You paid ${label(settlement.toPersonId)}'
        : toYou
        ? '${label(settlement.fromPersonId)} paid you'
        : '${label(settlement.fromPersonId)} paid '
              '${label(settlement.toPersonId)}';
    final note = settlement.note?.trim();
    final subtitle = (note == null || note.isEmpty)
        ? 'Settlement · ${relativeDateLabel(settlement.occurredAt)}'
        : '$note · ${relativeDateLabel(settlement.occurredAt)}';

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 72),
      child: Padding(
        padding: const EdgeInsets.only(left: 16, top: 12, bottom: 12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: scheme.surfaceContainerHighest,
              foregroundColor: scheme.onSurfaceVariant,
              child: const Icon(LucideIcons.checkCheck, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge,
                  ),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 150),
              child: Text(
                Money.format(settlement.amountPaise),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            PopupMenuButton<_SettlementMenuAction>(
              tooltip: 'More options for this settlement',
              icon: const Icon(LucideIcons.moreVertical, size: 20),
              onSelected: (_) => onDelete(),
              itemBuilder: (context) => const [
                PopupMenuItem<_SettlementMenuAction>(
                  value: _SettlementMenuAction.delete,
                  child: ListTile(
                    leading: Icon(LucideIcons.trash2, size: 18),
                    title: Text('Delete'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A real (non-null) value is required: PopupMenuButton ignores a null selection.
enum _SettlementMenuAction { delete }
