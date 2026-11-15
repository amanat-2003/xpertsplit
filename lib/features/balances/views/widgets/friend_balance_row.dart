import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/tap_scale.dart';
import '../../models/balance_summary.dart';

/// One friend and one amount. A plain Row (not ListTile) so it grows with the
/// text size. The words and +/- sign repeat what the colour says. Tap opens
/// Person detail.
class FriendBalanceRow extends StatelessWidget {
  const FriendBalanceRow({
    super.key,
    required this.balance,
    required this.theyOweYou,
    required this.onTap,
  });

  final FriendBalance balance;

  /// True: the friend owes you (green, +). False: you owe them (red, -).
  final bool theyOweYou;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;

    final phrase = theyOweYou ? 'owes you' : 'you owe';
    final amount = Money.format(balance.amount);
    final signed = theyOweYou ? '+$amount' : '−$amount';

    return Semantics(
      container: true,
      label: theyOweYou
          ? '${balance.name} owes you $amount'
          : 'You owe ${balance.name} $amount',
      child: ExcludeSemantics(
        child: TapScale(
          pressedScale: 0.98,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    PersonAvatar(
                      name: balance.name,
                      colorKey: balance.personId,
                      radius: 22,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            balance.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            phrase,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      signed,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theyOweYou ? colors.owed : colors.owe,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
