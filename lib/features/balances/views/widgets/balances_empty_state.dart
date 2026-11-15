import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Shown when nobody owes anything. [noExpensesYet] separates a brand-new
/// account from one where everything nets to zero.
class BalancesEmptyState extends StatelessWidget {
  const BalancesEmptyState({
    super.key,
    required this.noExpensesYet,
    required this.onAddExpense,
  });

  final bool noExpensesYet;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 0),
      child: Column(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: scheme.secondaryContainer,
            foregroundColor: scheme.onSecondaryContainer,
            child: Icon(
              noExpensesYet ? LucideIcons.receipt : LucideIcons.checkCircle2,
              size: 30,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            noExpensesYet ? 'No expenses yet' : 'All settled up',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            noExpensesYet
                ? 'Add your first expense to see who owes what.'
                : 'Nobody owes anything right now.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (noExpensesYet) ...[
            const SizedBox(height: 20),
            SizedBox(
              width: 200,
              child: FilledButton(
                onPressed: onAddExpense,
                child: const Text('Add expense'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
