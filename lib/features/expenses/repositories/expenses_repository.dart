import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_logger.dart';
import '../models/expense.dart';

/// The only class that talks to `transactions` / `splits`. Writes go through
/// the add_transaction / update_transaction RPCs so the transaction and all
/// its splits are saved atomically.
class ExpensesRepository {
  SupabaseClient get _client => Supabase.instance.client;

  static const String _columns =
      'id, reason, total_amount, occurred_at, created_at, link, '
      'splits(person_id, paid_amount, owed_amount)';

  Future<List<Expense>> fetchAll() async {
    appLogger.logBlue('ExpensesRepository: fetchAll');
    final rows = await _client
        .from('transactions')
        .select(_columns)
        .order('occurred_at', ascending: false)
        .order('created_at', ascending: false);
    return rows.map(Expense.fromMap).toList();
  }

  Future<String> add({
    required String reason,
    required int totalPaise,
    required DateTime occurredAt,
    required String? link,
    required List<ExpenseSplit> splits,
  }) async {
    final params = _params(reason, totalPaise, occurredAt, link, splits);
    appLogger.logBlue('ExpensesRepository: add_transaction $params');
    final id = await _client.rpc('add_transaction', params: params);
    appLogger.logGreen('ExpensesRepository: add_transaction -> id=$id');
    return id as String;
  }

  Future<void> update({
    required String id,
    required String reason,
    required int totalPaise,
    required DateTime occurredAt,
    required String? link,
    required List<ExpenseSplit> splits,
  }) async {
    final params = {
      'p_id': id,
      ..._params(reason, totalPaise, occurredAt, link, splits),
    };
    appLogger.logBlue('ExpensesRepository: update_transaction $params');
    await _client.rpc('update_transaction', params: params);
    appLogger.logGreen('ExpensesRepository: update_transaction ok (id=$id)');
  }

  Future<void> delete(String id) async {
    appLogger.logBlue('ExpensesRepository: delete($id)');
    await _client.from('transactions').delete().eq('id', id);
  }

  Map<String, dynamic> _params(
    String reason,
    int totalPaise,
    DateTime occurredAt,
    String? link,
    List<ExpenseSplit> splits,
  ) => {
    'p_reason': reason,
    'p_total_amount': totalPaise,
    'p_splits': [for (final s in splits) s.toRpc()],
    'p_occurred_at': occurredAt.toUtc().toIso8601String(),
    'p_link': link,
  };
}
