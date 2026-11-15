import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/widgets/confirm_delete_settlement.dart';
import '../../../core/widgets/list_shimmer.dart';
import '../../expenses/providers/expenses_provider.dart';
import '../../expenses/utils/date_labels.dart';
import '../../expense_detail/models/expense_detail_args.dart';
import '../../expense_detail/views/expense_detail_screen.dart';
import '../../people/providers/people_provider.dart';
import '../../settle_up/models/settlement.dart';
import '../../settle_up/providers/settle_up_provider.dart';
import '../utils/activity_entries.dart';
import 'widgets/expense_tile.dart';
import 'widgets/settlement_tile.dart';

/// Activity tab: every expense and settlement, newest first. Tap an expense
/// to see its breakdown (edit and delete live there); settlements can be deleted from their `⋮` menu.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer3<ExpensesProvider, SettleUpProvider, PeopleProvider>(
        builder: (context, expenses, settlements, people, _) {
          final me = people.people.where((p) => p.isSelf);
          final meId = me.isEmpty ? '' : me.first.id;
          String nameOf(String id) {
            for (final p in people.people) {
              if (p.id == id) return p.name;
            }
            return 'Someone';
          }

          final slivers = <Widget>[
            SliverAppBar(
              floating: true,
              toolbarHeight: 72,
              titleSpacing: 20,
              title: Text(
                'Activity',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            ...switch ((expenses.status, settlements.status)) {
              (ExpensesStatus.error, _) || (_, SettlementsStatus.error) => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _LoadError(
                    onRetry: () {
                      unawaited(expenses.load());
                      unawaited(settlements.load());
                    },
                  ),
                ),
              ],
              (ExpensesStatus.loaded, SettlementsStatus.loaded) =>
                _loadedSlivers(
                  context,
                  mergeActivity(expenses.expenses, settlements.settlements),
                  meId: meId,
                  nameOf: nameOf,
                ),
              _ => [const SliverToBoxAdapter(child: ListShimmer())],
            },
          ];

          return RefreshIndicator(
            onRefresh: () {
              appLogger.logBlue('Activity: pull to refresh');
              return Future.wait([expenses.load(), settlements.load()]);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: slivers,
            ),
          );
        },
      ),
    );
  }
}

class _EmptyPrompt extends StatelessWidget {
  const _EmptyPrompt();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: scheme.secondaryContainer,
            foregroundColor: scheme.onSecondaryContainer,
            child: const Icon(LucideIcons.receipt, size: 30),
          ),
          const SizedBox(height: 20),
          Text('No expenses yet', style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            'Tap Add expense to log the first one.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            LucideIcons.cloudOff,
            size: 44,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text("Couldn't load activity", style: theme.textTheme.titleMedium),
          const SizedBox(height: 16),
          SizedBox(
            width: 160,
            child: FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ),
        ],
      ),
    );
  }
}

/// The empty prompt, or the month sections when there is anything to show.
List<Widget> _loadedSlivers(
  BuildContext context,
  List<ActivityEntry> entries, {
  required String meId,
  required String Function(String) nameOf,
}) {
  if (entries.isEmpty) {
    return const [
      SliverFillRemaining(hasScrollBody: false, child: _EmptyPrompt()),
    ];
  }
  return _monthSections(context, entries, meId: meId, nameOf: nameOf);
}

/// One pinned month header plus a card of that month's entries. The list is
/// already newest first, so equal months are neighbours.
List<Widget> _monthSections(
  BuildContext context,
  List<ActivityEntry> all, {
  required String meId,
  required String Function(String) nameOf,
}) {
  final groups = <String, List<ActivityEntry>>{};
  for (final e in all) {
    groups.putIfAbsent(monthYearLabel(e.occurredAt), () => []).add(e);
  }
  final labels = groups.keys.toList();

  return [
    for (var g = 0; g < labels.length; g++)
      SliverMainAxisGroup(
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _MonthHeaderDelegate(labels[g]),
          ),
          SliverPadding(
            // Bottom space after the last card so the FAB and nav bar never
            // cover the final row.
            padding: EdgeInsets.fromLTRB(
              20,
              0,
              20,
              g == labels.length - 1 ? 140 : 8,
            ),
            sliver: SliverToBoxAdapter(
              child: Card(
                child: Column(
                  children: [
                    for (var i = 0; i < groups[labels[g]]!.length; i++) ...[
                      if (i > 0) const Divider(indent: 76),
                      switch (groups[labels[g]]![i]) {
                        ExpenseEntry(:final expense) => ExpenseTile(
                          key: ValueKey('expense_${expense.id}'),
                          expense: expense,
                          meId: meId,
                          nameOf: nameOf,
                          heroTag: 'expense-${expense.id}',
                          onTap: () {
                            appLogger.logBlue(
                              'Activity: tapped "${expense.reason}"',
                            );
                            openExpenseDetail(
                              context,
                              ExpenseDetailArgs(
                                expenseId: expense.id,
                                expense: expense,
                                heroTag: 'expense-${expense.id}',
                              ),
                            );
                          },
                        ),
                        SettlementEntry(:final settlement) => SettlementTile(
                          key: ValueKey('settlement_${settlement.id}'),
                          settlement: settlement,
                          meId: meId,
                          nameOf: nameOf,
                          onDelete: () => _deleteSettlement(
                            context,
                            settlement,
                            meId: meId,
                            nameOf: nameOf,
                          ),
                        ),
                      },
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
  ];
}

Future<void> _deleteSettlement(
  BuildContext context,
  Settlement settlement, {
  required String meId,
  required String Function(String) nameOf,
}) async {
  appLogger.logBlue(
    'Activity: delete settlement tapped (${settlement.id}, '
    '${settlement.amountPaise} paise)',
  );
  // The "other" person is whoever on the settlement is not you.
  final otherId = settlement.fromPersonId == meId
      ? settlement.toPersonId
      : settlement.fromPersonId;
  final confirmed = await confirmDeleteSettlement(
    context,
    amountPaise: settlement.amountPaise,
    otherName: nameOf(otherId),
  );
  if (!confirmed || !context.mounted) {
    appLogger.logBlue('Activity: delete settlement cancelled');
    return;
  }
  await context.read<SettleUpProvider>().delete(settlement.id);
}

class _MonthHeaderDelegate extends SliverPersistentHeaderDelegate {
  _MonthHeaderDelegate(this.label);

  final String label;

  @override
  double get minExtent => 40;

  @override
  double get maxExtent => 40;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final theme = Theme.of(context);
    return Container(
      // Opaque, so rows scroll cleanly underneath the pinned header.
      color: theme.scaffoldBackgroundColor,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_MonthHeaderDelegate oldDelegate) =>
      oldDelegate.label != label;
}
