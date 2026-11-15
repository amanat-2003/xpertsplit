import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/utils/money.dart';
import '../../../expenses/models/expense.dart';
import '../../../expenses/utils/date_labels.dart';

/// Reason, total, date and (plain text) link. This is the Hero destination.
class ExpenseHeaderCard extends StatelessWidget {
  const ExpenseHeaderCard({super.key, required this.expense});

  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final link = expense.link?.trim();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(expense.reason, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            // Scrolls sideways instead of wrapping, like Home's balance card.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(
                Money.format(expense.totalPaise),
                maxLines: 1,
                style: theme.textTheme.displaySmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              relativeDateLabel(expense.occurredAt),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (link != null && link.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(LucideIcons.link, size: 16, color: scheme.primary),
                  const SizedBox(width: 8),
                  // Plain text for now; tap-to-open isn't built yet.
                  Expanded(
                    child: Text(
                      link,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
