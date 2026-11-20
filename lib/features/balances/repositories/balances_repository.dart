import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_logger.dart';
import '../models/balance_pair.dart';
import '../models/settled_friends.dart';

/// Reads `pair_balances_named`, limited to pairs that involve "Me".
/// The only class that touches the balance views.
class BalancesRepository {
  SupabaseClient get _client => Supabase.instance.client;

  // "Me" never changes for a user, so look it up once.
  final Map<String, String> _selfIds = {};

  /// Pairs where [userId]'s own person is the debtor or the creditor,
  /// plus that person's id.
  Future<({String selfId, List<BalancePair> rows})> fetchMine(
    String userId,
  ) async {
    final selfId = await _selfId(userId);
    appLogger.logBlue('BalancesRepository: fetch pairs for self=$selfId');
    final rows = await _client
        .from('pair_balances_named')
        .select()
        .or('debtor_id.eq.$selfId,creditor_id.eq.$selfId');
    return (selfId: selfId, rows: rows.map(BalancePair.fromMap).toList());
  }

  /// Raw rows used to work out who is settled up. Splits are paged because
  /// Supabase returns at most 1000 rows per request.
  Future<Interactions> fetchInteractions() async {
    appLogger.logBlue('BalancesRepository: fetch interactions');
    final splitRows = <Map<String, dynamic>>[];
    const pageSize = 1000;
    for (var from = 0; ; from += pageSize) {
      final page = await _client
          .from('splits')
          .select('transaction_id, person_id')
          .order('id')
          .range(from, from + pageSize - 1);
      splitRows.addAll(page);
      if (page.length < pageSize) break;
    }
    final settlementRows = await _client
        .from('settlements')
        .select('from_person_id, to_person_id');
    final peopleRows = await _client.from('people').select('id, name');
    return Interactions(
      splits: [
        for (final r in splitRows)
          (
            transactionId: r['transaction_id'] as String,
            personId: r['person_id'] as String,
          ),
      ],
      settlements: [
        for (final r in settlementRows)
          (
            from: r['from_person_id'] as String,
            to: r['to_person_id'] as String,
          ),
      ],
      names: {
        for (final r in peopleRows) r['id'] as String: r['name'] as String,
      },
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
      // Right after sign-up, ensureSelfPerson may still be running.
      appLogger.logYellow('BalancesRepository: no self row yet, retrying');
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      id = await lookup();
    }
    if (id == null) throw StateError('No self person found');
    return _selfIds[userId] = id;
  }
}
