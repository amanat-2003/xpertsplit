import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../models/balance_summary.dart';

/// Net balance as the hero, with "You are owed" / "You owe" underneath so a
/// net of 0 never hides debts in both directions.
class BalanceSummaryCard extends StatelessWidget {
  const BalanceSummaryCard({super.key, required this.summary});

  final BalanceSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;
    final net = summary.net;

    final (String label, Color color, String amount) = net > 0
        ? ('You are owed overall', colors.owed, '+${Money.format(net)}')
        : net < 0
        ? ('You owe overall', colors.owe, '−${Money.format(-net)}')
        : ("You're even overall", scheme.onSurface, Money.format(0));

    return Semantics(
      container: true,
      label:
          '$label ${Money.format(net.abs())}. '
          'You are owed ${Money.format(summary.totalOwed)}. '
          'You owe ${Money.format(summary.totalOwe)}.',
      child: ExcludeSemantics(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                // Scrolls sideways instead of wrapping, like the preview card.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Text(
                    amount,
                    maxLines: 1,
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: color,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _Stat(
                        label: 'You are owed',
                        amount: Money.format(summary.totalOwed),
                        color: colors.owed,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _Stat(
                        label: 'You owe',
                        amount: Money.format(summary.totalOwe),
                        color: colors.owe,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.amount, required this.color});

  final String label;
  final String amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Text(
            amount,
            maxLines: 1,
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
