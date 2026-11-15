import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../utils/expense_detail_rows.dart';

/// One person's line in the split breakdown: what they paid, what they owe,
/// and the net. Words and a +/- sign carry the meaning, not colour alone.
class ExpenseSplitRow extends StatelessWidget {
  const ExpenseSplitRow({super.key, required this.row});

  final DetailRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;

    final (String amount, Color color) = switch (row.kind) {
      NetKind.getsBack => ('+${Money.format(row.net)}', colors.owed),
      NetKind.owes => ('−${Money.format(-row.net)}', colors.owe),
      NetKind.settled => ('', scheme.onSurfaceVariant),
    };

    return Semantics(
      container: true,
      label: row.semanticLabel,
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                PersonAvatar(
                  name: row.name,
                  colorKey: row.personId,
                  radius: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge,
                      ),
                      Text(
                        'Paid ${Money.format(row.paid)} · '
                        'Owes ${Money.format(row.owed)}',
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
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (amount.isNotEmpty)
                        Text(
                          amount,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: color,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      Text(
                        row.netWord,
                        maxLines: 1,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
