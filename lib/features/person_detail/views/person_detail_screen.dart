import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_messenger.dart';
import '../../../core/widgets/list_shimmer.dart';
import '../../auth/providers/auth_provider.dart';
import '../../people/models/person.dart';
import '../../people/views/widgets/person_menu_button.dart';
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

  void _settleUp() {
    appLogger.logBlue('PersonDetail: Settle up tapped (${friend.name})');
    AppMessenger.showInfo('Settle up is coming soon');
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
            onSettleUp: _settleUp,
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
