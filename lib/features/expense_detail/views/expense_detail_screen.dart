import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_router.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_messenger.dart';
import '../../../core/widgets/confirm_delete_expense.dart';
import '../../../core/widgets/hero_flight.dart';
import '../../../core/widgets/list_shimmer.dart';
import '../../expenses/models/expense.dart';
import '../../expenses/providers/expenses_provider.dart';
import '../../expenses/views/expense_form_screen.dart';
import '../../people/providers/people_provider.dart';
import '../models/expense_detail_args.dart';
import '../utils/expense_detail_rows.dart';
import 'widgets/expense_header_card.dart';
import 'widgets/expense_missing_state.dart';
import 'widgets/expense_paid_by_card.dart';
import 'widgets/expense_position_card.dart';
import 'widgets/expense_split_row.dart';

/// Opens the detail screen. Logs where it was opened from.
void openExpenseDetail(BuildContext context, ExpenseDetailArgs args) {
  appLogger.logOrange(
    'ExpenseDetail: open ${args.expenseId} from '
    '${args.fromPersonDetail ? 'Person detail (${args.friendName})' : 'Activity'}'
    ' (hero=${args.heroTag != null})',
  );
  context.push(AppRoutes.expenseDetail, extra: args);
}

/// Read-only breakdown of one expense: header, your position, who paid, and
/// each person's paid/owes/net.
///
/// Data: [ExpenseDetailArgs.expense] is only the first frame. Every rebuild
/// looks the expense up again by id in [ExpensesProvider], so an edit shows
/// up here by itself, and a delete elsewhere closes this screen.
class ExpenseDetailScreen extends StatefulWidget {
  const ExpenseDetailScreen({super.key, required this.args});

  final ExpenseDetailArgs args;

  @override
  State<ExpenseDetailScreen> createState() => _ExpenseDetailScreenState();
}

enum _MenuAction { delete }

class _ExpenseDetailScreenState extends State<ExpenseDetailScreen> {
  /// True while a delete is running (and after it succeeded, until we pop), so
  /// the menu can't start a second delete and the screen doesn't flash
  /// "no longer exists" for our own delete.
  bool _deleting = false;

  /// True once a pop has been scheduled, so it only happens once.
  bool _closing = false;

  Future<void> _delete(Expense expense) async {
    if (_deleting) return;
    HapticFeedback.selectionClick();
    appLogger.logBlue('ExpenseDetail: delete tapped (${expense.id})');
    final confirmed = await confirmDeleteExpense(
      context,
      reason: expense.reason,
      totalPaise: expense.totalPaise,
    );
    if (!confirmed || !mounted) {
      appLogger.logBlue('ExpenseDetail: delete cancelled');
      return;
    }
    setState(() => _deleting = true);
    final ok = await context.read<ExpensesProvider>().delete(expense);
    if (!mounted) return;
    if (ok) {
      appLogger.logGreen('ExpenseDetail: deleted ${expense.id}, closing');
      HapticFeedback.mediumImpact();
      AppMessenger.showInfo('Expense deleted');
      _closing = true;
      if (context.canPop()) context.pop();
    } else {
      appLogger.logRed('ExpenseDetail: delete failed, staying open');
      setState(() => _deleting = false);
    }
  }

  void _edit(Expense expense) {
    HapticFeedback.selectionClick();
    appLogger.logBlue('ExpenseDetail: edit tapped (${expense.id})');
    openExpenseForm(context, expense: expense);
  }

  /// The expense is gone (deleted from the form, or elsewhere): leave once.
  void _closeBecauseMissing() {
    if (_closing) return;
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      appLogger.logYellow(
        'ExpenseDetail: ${widget.args.expenseId} no longer exists, closing',
      );
      if (context.canPop()) context.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final args = widget.args;
    final expenses = context.watch<ExpensesProvider>();
    final people = context.watch<PeopleProvider>();

    Expense? expense;
    for (final e in expenses.expenses) {
      if (e.id == args.expenseId) expense = e;
    }
    // The list may not be loaded yet; the passed copy covers that gap.
    if (expense == null && expenses.status != ExpensesStatus.loaded) {
      expense = args.expense;
    }

    if (expense == null) {
      final stillLoading = expenses.status != ExpensesStatus.loaded;
      if (!stillLoading && !_deleting) _closeBecauseMissing();
      return Scaffold(
        appBar: AppBar(title: const Text('Expense')),
        body: stillLoading
            ? const ListShimmer()
            : (_deleting
                  ? const SizedBox.shrink()
                  : const ExpenseMissingState()),
      );
    }

    String nameOf(String id) {
      for (final p in people.people) {
        if (p.id == id) return p.name;
      }
      return 'Unknown';
    }

    final me = people.people.where((p) => p.isSelf);
    final meId = me.isEmpty ? '' : me.first.id;
    final rows = buildDetailRows(expense, meId: meId, nameOf: nameOf);
    final mine = expense.splitOf(meId);
    final payers = [
      for (final r in rows)
        if (r.paid > 0) r,
    ];

    // Skip the Hero when the system asks for reduced motion (the Activity
    // row skips it too, so both ends agree).
    final useHero =
        args.heroTag != null && !MediaQuery.disableAnimationsOf(context);
    Widget header = ExpenseHeaderCard(expense: expense);
    if (useHero) {
      header = Hero(
        tag: args.heroTag!,
        flightShuttleBuilder: safeHeroFlight,
        child: header,
      );
    }

    final theme = Theme.of(context);
    final expenseForActions = expense;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense'),
        actions: [
          IconButton(
            tooltip: 'Edit expense',
            icon: const Icon(LucideIcons.pencil),
            onPressed: _deleting ? null : () => _edit(expenseForActions),
          ),
          PopupMenuButton<_MenuAction>(
            tooltip: 'More options',
            enabled: !_deleting,
            icon: const Icon(LucideIcons.moreVertical),
            onSelected: (_) => _delete(expenseForActions),
            itemBuilder: (context) => const [
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.delete,
                child: ListTile(
                  leading: Icon(LucideIcons.trash2, size: 18),
                  title: Text('Delete expense'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          header,
          const SizedBox(height: 12),
          ExpensePositionCard(
            myNet: mine?.net ?? 0,
            involved: mine != null,
            totalPaise: expense.totalPaise,
            args: args,
          ),
          const SizedBox(height: 12),
          ExpensePaidByCard(rows: payers),
          const SizedBox(height: 12),
          Text('Split', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const Divider(indent: 68),
                  ExpenseSplitRow(row: rows[i]),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Added on ${_addedOn(expense.createdAt)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// "12 Nov 2026, 3:45 pm" -- relativeDateLabel would say "Today", which is
  /// less useful for a footer meant to show when it was entered.
  String _addedOn(DateTime t) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.hour < 12 ? 'am' : 'pm';
    return '${t.day} ${months[t.month - 1]} ${t.year}, $hour12:$minute $period';
  }
}
