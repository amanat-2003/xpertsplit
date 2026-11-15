import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_router.dart';
import '../../../core/utils/app_logger.dart';
import '../../balances/models/balance_summary.dart';
import '../../balances/providers/balances_provider.dart';
import '../../balances/views/widgets/balance_section.dart';
import '../../balances/views/widgets/balance_summary_card.dart';
import '../../balances/views/widgets/balances_empty_state.dart';
import '../../balances/views/widgets/balances_load_error.dart';
import '../../balances/views/widgets/balances_shimmer.dart';
import '../../expenses/providers/expenses_provider.dart';
import '../../expenses/views/expense_form_screen.dart';
import '../../person_detail/models/person_ref.dart';
import 'widgets/home_header.dart';

/// Greeting, net balance card and who owes whom. The whole page scrolls as one
/// so it copes with long lists and large text.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Consumer2<BalancesProvider, ExpensesProvider>(
          builder: (context, balances, expenses, _) {
            return RefreshIndicator(
              onRefresh: balances.load,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(24, 16, 24, 24),
                    sliver: SliverToBoxAdapter(child: HomeHeader()),
                  ),
                  SliverPadding(
                    // Bottom space so the FAB and nav bar never cover the last row.
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 140),
                    sliver: SliverToBoxAdapter(
                      child: _Body(balances: balances, expenses: expenses),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.balances, required this.expenses});

  final BalancesProvider balances;
  final ExpensesProvider expenses;

  @override
  Widget build(BuildContext context) {
    switch (balances.status) {
      case BalancesStatus.idle:
      case BalancesStatus.loading:
        return const BalancesShimmer();
      case BalancesStatus.error:
        return BalancesLoadError(onRetry: balances.load);
      case BalancesStatus.loaded:
        final summary = balances.summary;
        if (summary.isEmpty) {
          // "No expenses yet" needs the expense list; wait for it so a new
          // user is not briefly told they are settled up.
          if (expenses.status == ExpensesStatus.idle ||
              expenses.status == ExpensesStatus.loading) {
            return const BalancesShimmer();
          }
          return BalancesEmptyState(
            noExpensesYet: expenses.expenses.isEmpty,
            onAddExpense: () => openExpenseForm(context),
          );
        }
        return _Loaded(summary: summary);
    }
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.summary});

  final BalanceSummary summary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BalanceSummaryCard(summary: summary),
        if (summary.owedToYou.isNotEmpty) ...[
          const SizedBox(height: 28),
          BalanceSection(
            title: 'Owed to you',
            balances: summary.owedToYou,
            theyOweYou: true,
            onTapFriend: (friend) => _openPersonDetail(context, friend),
          ),
        ],
        if (summary.youOwe.isNotEmpty) ...[
          const SizedBox(height: 28),
          BalanceSection(
            title: 'You owe',
            balances: summary.youOwe,
            theyOweYou: false,
            onTapFriend: (friend) => _openPersonDetail(context, friend),
          ),
        ],
      ],
    );
  }
}

void _openPersonDetail(BuildContext context, FriendBalance friend) {
  appLogger.logBlue('Home: tapped ${friend.name}');
  context.push(
    AppRoutes.person,
    extra: PersonRef(id: friend.personId, name: friend.name),
  );
}
