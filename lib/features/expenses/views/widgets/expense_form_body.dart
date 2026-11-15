import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/amount_field.dart';
import '../../../../core/widgets/tap_scale.dart';
import '../../providers/expense_form_provider.dart';

/// Reason, amount, the "Paid by ... and split ..." sentence and a preview of
/// who pays/owes what.
class ExpenseFormBody extends StatelessWidget {
  const ExpenseFormBody({
    super.key,
    required this.reasonController,
    required this.amountController,
    required this.onPickPayer,
    required this.onPickSplit,
  });

  final TextEditingController reasonController;
  final TextEditingController amountController;
  final VoidCallback onPickPayer;
  final VoidCallback onPickSplit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final form = context.read<ExpenseFormProvider>();

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Selector<ExpenseFormProvider, String?>(
            selector: (_, f) => f.reasonError,
            builder: (context, error, _) => TextField(
              controller: reasonController,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              maxLength: 100,
              buildCounter:
                  (
                    _, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) => null,
              decoration: InputDecoration(
                hintText: 'Enter a reason',
                errorText: error,
                prefixIcon: const Icon(LucideIcons.receipt),
              ),
              onChanged: form.setReason,
            ),
          ),
          const SizedBox(height: 16),
          // The amount is the hero of the screen: big and centred, with the
          // rupee sign always visible next to the number.
          Selector<ExpenseFormProvider, String?>(
            selector: (_, f) => f.amountError,
            builder: (context, error, _) => AmountField(
              controller: amountController,
              errorText: error,
              onChanged: form.setAmountText,
            ),
          ),
          const SizedBox(height: 24),
          Consumer<ExpenseFormProvider>(
            builder: (context, f, _) => Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                Text('Paid by', style: theme.textTheme.bodyLarge),
                _PillButton(
                  label: f.payerLabel,
                  semanticLabel: 'Paid by ${f.payerLabel}. Tap to change',
                  onTap: onPickPayer,
                ),
                Text('and split', style: theme.textTheme.bodyLarge),
                _PillButton(
                  label: f.splitLabel,
                  semanticLabel: 'Split ${f.splitLabel}. Tap to change',
                  onTap: onPickSplit,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Consumer<ExpenseFormProvider>(
            builder: (context, f, _) {
              if (f.participants.length < 2) {
                return Text(
                  'Add a friend above to split this expense with.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                );
              }
              if (f.totalPaise != null && f.splitError != null) {
                return Text(
                  f.splitError!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.error,
                  ),
                );
              }
              final rows = f.preview;
              if (rows == null) return const SizedBox.shrink();
              final colors = theme.extension<AppColors>()!;

              // Your own position is the only thing coloured, and always with
              // words: red/green mean "you owe" / "you get back" everywhere.
              final mine = rows.where((r) => r.person.isSelf);
              final net = mine.isEmpty
                  ? null
                  : mine.first.paid - mine.first.owed;
              final (String summary, Color summaryColor) = net == null
                  ? ("You're not part of this expense", scheme.onSurfaceVariant)
                  : net > 0
                  ? ('You get back ${Money.format(net)}', colors.owed)
                  : net < 0
                  ? ('You owe ${Money.format(-net)}', colors.owe)
                  : ("You're all square", scheme.onSurfaceVariant);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    summary,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: summaryColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Column(
                        children: [
                          for (final row in rows)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              // Both sides flex and may wrap, so big text sizes
                              // and long names never overflow.
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      row.person.isSelf
                                          ? 'You'
                                          : row.person.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    flex: 2,
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      reverse: true,
                                      child: Text.rich(
                                        TextSpan(
                                          children: [
                                            if (row.paid > 0)
                                              TextSpan(
                                                text:
                                                    'paid ${Money.format(row.paid)}',
                                                style: TextStyle(
                                                  color: colors.owed,
                                                ),
                                              ),
                                            if (row.paid > 0 && row.owed > 0)
                                              TextSpan(
                                                text: ' · ',
                                                style: TextStyle(
                                                  color: scheme.onSurfaceVariant,
                                                ),
                                              ),
                                            if (row.owed > 0)
                                              TextSpan(
                                                text:
                                                    'owes ${Money.format(row.owed)}',
                                                style: TextStyle(
                                                  color: colors.owe,
                                                ),
                                              ),
                                          ],
                                        ),
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.semanticLabel,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapScale(
      child: Semantics(
        button: true,
        label: semanticLabel,
        excludeSemantics: true,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 18),
          ),
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}
