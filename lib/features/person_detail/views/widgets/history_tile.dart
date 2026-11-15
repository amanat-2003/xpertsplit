import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../expenses/utils/date_labels.dart';
import '../../models/history_entry.dart';

/// One row: a shared expense or a settlement between you and this friend.
/// An expense row opens the expense detail; a settlement row only has Delete.
class HistoryTile extends StatelessWidget {
  const HistoryTile({
    super.key,
    required this.entry,
    required this.friendName,
    this.onDeleteSettlement,
    this.onOpenExpense,
  });

  final HistoryEntry entry;
  final String friendName;

  /// Called when the user picks Delete on a settlement row. Expense rows are
  /// read-only here, so they never use it.
  final VoidCallback? onDeleteSettlement;

  /// Called when an expense row is tapped.
  final VoidCallback? onOpenExpense;

  @override
  Widget build(BuildContext context) {
    return switch (entry) {
      TransactionHistoryEntry e => _TransactionRow(
        entry: e,
        onTap: onOpenExpense,
      ),
      SettlementHistoryEntry e => _SettlementRow(
        entry: e,
        friendName: friendName,
        onDelete: onDeleteSettlement,
      ),
    };
  }
}

/// A shared expense: its pairwise slice between you and this one friend (not
/// your whole-transaction position, which can involve other people too).
class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.entry, required this.onTap});

  final TransactionHistoryEntry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;

    final color = entry.friendOwesYou ? colors.owed : colors.owe;
    final text = entry.friendOwesYou
        ? 'owes you ${Money.format(entry.pairAmountPaise)}'
        : 'you owe ${Money.format(entry.pairAmountPaise)}';

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: scheme.secondaryContainer,
                foregroundColor: scheme.onSecondaryContainer,
                child: const Icon(LucideIcons.receipt, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.reason,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge,
                    ),
                    Text(
                      '${entry.payerText} · ${relativeDateLabel(entry.occurredAt)}',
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      Money.format(entry.totalPaise),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      text,
                      maxLines: 2,
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: color),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A direct repayment. Neutral colour -- it resolves a debt, it isn't a new
/// one -- and a distinct icon so it doesn't read as "just another expense".
class _SettlementRow extends StatelessWidget {
  const _SettlementRow({
    required this.entry,
    required this.friendName,
    required this.onDelete,
  });

  final SettlementHistoryEntry entry;
  final String friendName;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final note = entry.note?.trim();
    final title = (note == null || note.isEmpty) ? 'Settlement' : note;
    final subtitle = entry.selfPaid
        ? 'You paid $friendName'
        : '$friendName paid you';

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 72),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                    '$subtitle · ${relativeDateLabel(entry.occurredAt)}',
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
            Text(
              Money.format(entry.amountPaise),
              style: theme.textTheme.titleMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (onDelete != null)
              PopupMenuButton<_SettlementMenuAction>(
                tooltip: 'More options for this settlement',
                icon: const Icon(LucideIcons.moreVertical, size: 20),
                onSelected: (_) => onDelete!(),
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
