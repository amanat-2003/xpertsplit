import 'package:flutter/material.dart';

import '../../../../core/utils/money.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../utils/expense_detail_rows.dart';

/// Who paid, and how much each (one row per payer).
class ExpensePaidByCard extends StatelessWidget {
  const ExpensePaidByCard({super.key, required this.rows});

  /// Only rows with paid > 0, already ordered.
  final List<DetailRow> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Paid by', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final row in rows)
              Semantics(
                container: true,
                label:
                    '${row.isMe ? 'You' : row.name} paid '
                    '${Money.format(row.paid)}',
                child: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        PersonAvatar(
                          name: row.name,
                          colorKey: row.personId,
                          radius: 18,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            row.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyLarge,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          Money.format(row.paid),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
