import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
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
            builder: (context, error, _) => _AmountField(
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

/// Big centred amount with the ₹ sign next to the number. Built by hand because
/// InputDecoration's prefix is hidden while the field is empty and unfocused,
/// and otherwise sticks to the left edge. Mimics the theme's input look
/// (fill, border, focus ring, error state).
class _AmountField extends StatefulWidget {
  const _AmountField({
    required this.controller,
    required this.onChanged,
    this.errorText,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? errorText;

  @override
  State<_AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<_AmountField> {
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasError = widget.errorText != null;
    final style = theme.textTheme.displaySmall;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListenableBuilder(
          listenable: _focus,
          builder: (context, _) {
            final focused = _focus.hasFocus;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _focus.requestFocus,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: hasError
                        ? scheme.error
                        : (focused ? scheme.primary : scheme.outline),
                    width: focused || hasError ? 2 : 1.2,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '₹',
                      style: style?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(width: 8),
                    // Sized to its text so the sign hugs the number.
                    Flexible(
                      child: IntrinsicWidth(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 96),
                          child: TextField(
                            controller: widget.controller,
                            focusNode: _focus,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            textInputAction: TextInputAction.done,
                            inputFormatters: const [AmountInputFormatter()],
                            style: style,
                            decoration: InputDecoration(
                              hintText: '0.00',
                              hintStyle: style?.copyWith(
                                color: scheme.onSurfaceVariant.withValues(
                                  alpha: 0.6,
                                ),
                              ),
                              filled: false,
                              isDense: true,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onChanged: widget.onChanged,
                            onSubmitted: (_) => _focus.unfocus(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
            child: Text(
              widget.errorText!,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ),
      ],
    );
  }
}
