import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_logger.dart';
import '../../balances/models/balance_pair.dart';
import '../models/history_entry.dart';

/// Reads the relationship between "Me" and one friend: the current pairwise
/// balance (`pair_balances_named`) and the full shared history
/// (`pair_transactions` + `settlements`). Deliberately its own repository,
/// not reusing BalancesRepository/ExpensesRepository, so this screen is
/// unaffected by whatever those two change into later.
class PersonDetailRepository {
  SupabaseClient get _client => Supabase.instance.client;

  // "Me" never changes for a user, so look it up once (same pattern as
  // BalancesRepository -- duplicated on purpose, see class doc).
  final Map<String, String> _selfIds = {};

  Future<({String selfId, BalancePair? summary, List<HistoryEntry> history})>
  fetchFor(String userId, String friendId, String friendName) async {
    final selfId = await _selfId(userId);
    appLogger.logBlue(
      'PersonDetailRepository: fetch self=$selfId friend=$friendId',
    );

    final pairFilter =
        'and(debtor_id.eq.$selfId,creditor_id.eq.$friendId),'
        'and(debtor_id.eq.$friendId,creditor_id.eq.$selfId)';

    final summaryRow = await _client
        .from('pair_balances_named')
        .select()
        .or(pairFilter)
        .maybeSingle();

    final transactionRows = await _client
        .from('pair_transactions')
        .select()
        .or(pairFilter)
        .order('occurred_at', ascending: false);

    final settlementRows = await _client
        .from('settlements')
        .select()
        .or(
          'and(from_person_id.eq.$selfId,to_person_id.eq.$friendId),'
          'and(from_person_id.eq.$friendId,to_person_id.eq.$selfId)',
        )
        .order('occurred_at', ascending: false);

    final history = <HistoryEntry>[
      for (final row in transactionRows)
        TransactionHistoryEntry.fromRow(
          row,
          selfId: selfId,
          friendId: friendId,
          friendName: friendName,
        ),
      for (final row in settlementRows)
        SettlementHistoryEntry.fromRow(row, selfId: selfId),
    ]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

    appLogger.logGreen(
      'PersonDetailRepository: loaded summary=${summaryRow != null} '
      'history=${history.length} '
      '(transactions=${transactionRows.length}, '
      'settlements=${settlementRows.length})',
    );

    return (
      selfId: selfId,
      summary: summaryRow == null ? null : BalancePair.fromMap(summaryRow),
      history: history,
    );
  }

  Future<String> _selfId(String userId) async {
    final cached = _selfIds[userId];
    if (cached != null) return cached;

    Future<String?> lookup() async {
      final row = await _client
          .from('people')
          .select('id')
          .eq('is_self', true)
          .maybeSingle();
      return row?['id'] as String?;
    }

    var id = await lookup();
    if (id == null) {
      // Right after sign-up, ensureSelfPerson may still be running. In
      // practice Person detail is only reached well after sign-up, but this
      // keeps the same safety net as BalancesRepository/PeopleProvider.
      appLogger.logYellow('PersonDetailRepository: no self row yet, retrying');
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      id = await lookup();
    }
    if (id == null) throw StateError('No self person found');
    return _selfIds[userId] = id;
  }
}
