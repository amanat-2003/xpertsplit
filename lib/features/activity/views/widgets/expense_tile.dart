import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/hero_flight.dart';
import '../../../../core/widgets/tap_scale.dart';
import '../../../expenses/models/expense.dart';
import '../../../expenses/utils/date_labels.dart';

/// One expense row: reason, who paid and when, the total, and your position.
class ExpenseTile extends StatelessWidget {
  const ExpenseTile({
    super.key,
    required this.expense,
    required this.meId,
    required this.nameOf,
    required this.onTap,
    this.heroTag,
  });

  final Expense expense;
  final String meId;
  final String Function(String personId) nameOf;
  final VoidCallback onTap;

  /// Hero tag shared with the detail screen's header; null skips the Hero.
  final String? heroTag;

  String get _payerText {
    final payers = [
      for (final s in expense.splits)
        if (s.paid > 0) s.personId,
    ];
    if (payers.length == 1) {
      return payers.first == meId ? 'You paid' : '${nameOf(payers.first)} paid';
    }
    return '${payers.length} people paid';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;

    // Your net position: +ve you lent, -ve you owe. Words + sign, not colour alone.
    final mine = expense.splitOf(meId);
    final (String text, Color color) = mine == null
        ? ('not involved', scheme.onSurfaceVariant)
        : mine.net > 0
        ? ('you lent ${Money.format(mine.net)}', colors.owed)
        : mine.net < 0
        ? ('you owe ${Money.format(-mine.net)}', colors.owe)
        : ('no balance change', scheme.onSurfaceVariant);

    // A plain Row (not ListTile) so the row grows with the text size instead
    // of overflowing its fixed tile height.
    Widget content = Row(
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
                expense.reason,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge,
              ),
              Text(
                '$_payerText · ${relativeDateLabel(expense.occurredAt)}',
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
        // Capped so big text ellipsizes here instead of squeezing the title.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 150),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Money.format(expense.totalPaise),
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
    );

    // Hero into the detail header, unless motion is reduced (the detail
    // screen makes the same check, so both ends agree).
    if (heroTag != null && !MediaQuery.disableAnimationsOf(context)) {
      content = Hero(
        tag: heroTag!,
        flightShuttleBuilder: safeHeroFlight,
        child: Material(type: MaterialType.transparency, child: content),
      );
    }

    return TapScale(
      pressedScale: 0.98,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: content,
          ),
        ),
      ),
    );
  }
}
