import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../models/balance_summary.dart';
import 'friend_balance_row.dart';

/// "Owed to you" or "You owe": a header with the section total, then the rows.
class BalanceSection extends StatelessWidget {
  const BalanceSection({
    super.key,
    required this.title,
    required this.balances,
    required this.theyOweYou,
    required this.onTapFriend,
  });

  final String title;
  final List<FriendBalance> balances;
  final bool theyOweYou;
  final void Function(FriendBalance) onTapFriend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;
    final total = balances.fold<int>(0, (sum, b) => sum + b.amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Row(
            children: [
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              Text(
                Money.format(total),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theyOweYou ? colors.owed : colors.owe,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < balances.length; i++) ...[
                if (i > 0) const Divider(indent: 76),
                FriendBalanceRow(
                  key: ValueKey(balances[i].personId),
                  balance: balances[i],
                  theyOweYou: theyOweYou,
                  onTap: () => onTapFriend(balances[i]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
