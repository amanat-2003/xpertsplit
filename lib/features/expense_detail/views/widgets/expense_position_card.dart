import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../models/expense_detail_args.dart';

/// Your own position in this expense, plus (when opened from Person detail)
/// that friend's slice, so the two screens' numbers can be reconciled.
class ExpensePositionCard extends StatelessWidget {
  const ExpensePositionCard({
    super.key,
    required this.myNet,
    required this.involved,
    required this.totalPaise,
    required this.args,
  });

  /// Paid minus owed for you, in paise. Ignored when [involved] is false.
  final int myNet;
  final bool involved;
  final int totalPaise;
  final ExpenseDetailArgs args;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;

    final (String text, Color color) = !involved
        ? ("You weren't part of this expense", scheme.onSurfaceVariant)
        : myNet > 0
        ? ('You get back ${Money.format(myNet)}', colors.owed)
        : myNet < 0
        ? ('You owe ${Money.format(-myNet)}', colors.owe)
        : ('You are settled on this expense', scheme.onSurfaceVariant);

    String? friendLine;
    Color? friendColor;
    if (args.fromPersonDetail) {
      final amount = Money.format(args.pairAmountPaise!);
      final owesYou = args.friendOwesYou!;
      friendLine = owesYou
          ? '${args.friendName} owes you $amount from this expense '
                '(total ${Money.format(totalPaise)})'
          : 'You owe ${args.friendName} $amount from this expense '
                '(total ${Money.format(totalPaise)})';
      friendColor = owesYou ? colors.owed : colors.owe;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              text,
              style: theme.textTheme.titleMedium?.copyWith(color: color),
            ),
            if (friendLine != null) ...[
              const SizedBox(height: 8),
              Text(
                friendLine,
                style: theme.textTheme.bodyMedium?.copyWith(color: friendColor),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
