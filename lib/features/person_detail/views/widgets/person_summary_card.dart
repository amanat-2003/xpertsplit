import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';

/// The pairwise net with one friend, as the hero. Same visual language as
/// Home's BalanceSummaryCard, but there's only one number here -- it's
/// already the one relationship, not a whole-group net that could hide
/// anything.
class PersonSummaryCard extends StatelessWidget {
  const PersonSummaryCard({
    super.key,
    required this.friendName,
    required this.net,
  });

  final String friendName;

  /// Positive: friend owes you. Negative: you owe friend. 0: settled.
  final int net;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;

    final (String label, Color color, String amount) = net > 0
        ? ('$friendName owes you', colors.owed, '+${Money.format(net)}')
        : net < 0
        ? ('You owe $friendName', colors.owe, '−${Money.format(-net)}')
        : (
            'All settled up with $friendName',
            scheme.onSurface,
            Money.format(0),
          );

    return Semantics(
      container: true,
      label: net == 0 ? label : '$label ${Money.format(net.abs())}',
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
                if (net != 0) ...[
                  const SizedBox(height: 4),
                  // Scrolls sideways instead of wrapping, like Home's card.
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
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
