import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/confirm_delete_settlement.dart';
import '../../../core/widgets/list_shimmer.dart';
import '../../../core/utils/app_messenger.dart';
import '../../auth/providers/auth_provider.dart';
import '../../expense_detail/models/expense_detail_args.dart';
import '../../expense_detail/views/expense_detail_screen.dart';
import '../../expenses/providers/expenses_provider.dart';
import '../../people/models/person.dart';
import '../../people/views/widgets/person_menu_button.dart';
import '../../settle_up/models/settle_request.dart';
import '../../settle_up/providers/settle_up_provider.dart';
import '../models/history_entry.dart';
import '../models/person_ref.dart';
import '../providers/person_detail_provider.dart';
import '../repositories/person_detail_repository.dart';
import '../utils/remind_message.dart';
import 'widgets/history_tile.dart';
import 'widgets/person_detail_actions.dart';
import 'widgets/person_detail_empty_state.dart';
import 'widgets/person_detail_load_error.dart';
import 'widgets/person_summary_card.dart';

/// Who owes whom with one friend, and the shared history between you.
/// Reached from a Home or People row tap. Full screen, no bottom nav --
/// same convention as the expense form and settings.
class PersonDetailScreen extends StatelessWidget {
  const PersonDetailScreen({super.key, required this.friend});

  final PersonRef friend;

  @override
  Widget build(BuildContext context) {
    // The route sits behind the auth guard, so a user id always exists here.
    final userId = context.read<AuthProvider>().user!.id;

    return ChangeNotifierProvider(
      create: (_) => PersonDetailProvider(
        PersonDetailRepository(),
        userId: userId,
        friendId: friend.id,
        friendName: friend.name,
      )..load(),
      child: _PersonDetailView(friend: friend),
    );
  }
}

class _PersonDetailView extends StatelessWidget {
  const _PersonDetailView({required this.friend});

  final PersonRef friend;

  @override
  Widget build(BuildContext context) {
    // Enough to drive the menu's rename sheet and delete confirm -- isSelf
    // is always false here, "Me" never has a Person detail screen.
    final person = Person(id: friend.id, name: friend.name, isSelf: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(friend.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          PersonMenuButton(
            person: person,
            onDeleted: () {
              appLogger.logBlue(
                'PersonDetail: ${friend.name} deleted, closing',
              );
              if (context.canPop()) context.pop();
            },
          ),
        ],
      ),
      body: Consumer<PersonDetailProvider>(
        builder: (context, provider, _) => RefreshIndicator(
          onRefresh: provider.load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                // Bottom space so the nav bar/gesture area never covers the
                // last row (this screen has no FAB, so less than Home's).
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                sliver: SliverToBoxAdapter(
                  child: _Body(provider: provider, friend: friend),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.provider, required this.friend});

  final PersonDetailProvider provider;
  final PersonRef friend;

  @override
  Widget build(BuildContext context) {
    switch (provider.status) {
      case PersonDetailStatus.loading:
        return const ListShimmer();
      case PersonDetailStatus.error:
        return PersonDetailLoadError(onRetry: provider.load);
      case PersonDetailStatus.loaded:
        return _Loaded(provider: provider, friend: friend);
    }
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.provider, required this.friend});

  final PersonDetailProvider provider;
  final PersonRef friend;

  Future<void> _settleUp(BuildContext context) async {
    appLogger.logBlue(
      'PersonDetail: Settle up tapped (${friend.name}, net=${provider.net})',
    );
    final saved = await context.push<bool>(
      AppRoutes.settle,
      extra: SettleRequest(
        friendId: friend.id,
        friendName: friend.name,
        selfId: provider.selfId,
        net: provider.net,
      ),
    );
    appLogger.logBlue('PersonDetail: back from Settle up (saved=$saved)');
    // Reload so the balance and history reflect the new settlement.
    if (saved == true) unawaited(provider.load());
  }

  Future<void> _deleteSettlement(
    BuildContext context,
    SettlementHistoryEntry entry,
  ) async {
    appLogger.logBlue(
      'PersonDetail: delete settlement tapped (${entry.settlementId}, '
      '${entry.amountPaise} paise)',
    );
    final confirmed = await confirmDeleteSettlement(
      context,
      amountPaise: entry.amountPaise,
      otherName: friend.name,
    );
    if (!confirmed || !context.mounted) {
      appLogger.logBlue('PersonDetail: delete settlement cancelled');
      return;
    }
    final ok = await context.read<SettleUpProvider>().delete(
      entry.settlementId,
    );
    if (ok) unawaited(provider.load());
  }

  void _openExpense(BuildContext context, TransactionHistoryEntry entry) {
    appLogger.logBlue(
      'PersonDetail: expense row tapped (${entry.transactionId})',
    );
    // ExpensesProvider holds every expense; the detail screen reads it by id.
    final found = context.read<ExpensesProvider>().expenses.where(
      (e) => e.id == entry.transactionId,
    );
    if (found.isEmpty) {
      appLogger.logYellow(
        'PersonDetail: expense ${entry.transactionId} not in ExpensesProvider',
      );
      AppMessenger.showError(
        "Couldn't open that expense. Pull to refresh and try again",
      );
      return;
    }
    openExpenseDetail(
      context,
      ExpenseDetailArgs(
        expenseId: entry.transactionId,
        expense: found.first,
        friendName: friend.name,
        pairAmountPaise: entry.pairAmountPaise,
        friendOwesYou: entry.friendOwesYou,
      ),
    );
  }

  void _remind() {
    final text = remindMessage(friendName: friend.name, net: provider.net);
    appLogger.logBlue('PersonDetail: Remind tapped (${friend.name})');
    unawaited(Share.share(text));
  }

  String _keyFor(HistoryEntry e) => switch (e) {
    TransactionHistoryEntry t => 'tx_${t.transactionId}',
    SettlementHistoryEntry s => 'settle_${s.settlementId}',
  };

  @override
  Widget build(BuildContext context) {
    final net = provider.net;
    final history = provider.history;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PersonSummaryCard(friendName: friend.name, net: net),
        if (net != 0) ...[
          const SizedBox(height: 20),
          PersonDetailActions(
            net: net,
            onSettleUp: () => _settleUp(context),
            onRemind: _remind,
          ),
        ],
        const SizedBox(height: 28),
        if (history.isEmpty)
          PersonDetailEmptyState(friendName: friend.name)
        else ...[
          Text('History', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < history.length; i++) ...[
                  if (i > 0) const Divider(indent: 76),
                  HistoryTile(
                    key: ValueKey(_keyFor(history[i])),
                    entry: history[i],
                    friendName: friend.name,
                    onOpenExpense: switch (history[i]) {
                      TransactionHistoryEntry t => () => _openExpense(
                        context,
                        t,
                      ),
                      SettlementHistoryEntry() => null,
                    },
                    onDeleteSettlement: switch (history[i]) {
                      SettlementHistoryEntry s => () => _deleteSettlement(
                        context,
                        s,
                      ),
                      TransactionHistoryEntry() => null,
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
