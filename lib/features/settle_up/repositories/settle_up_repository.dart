import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_logger.dart';
import '../models/settlement.dart';

/// The only class that writes to `settlements`, and the reader for the
/// Activity tab. Person detail reads its own pairwise slice through
/// PersonDetailRepository.
class SettleUpRepository {
  SupabaseClient get _client => Supabase.instance.client;

  Future<List<Settlement>> fetchAll() async {
    appLogger.logBlue('SettleUpRepository: fetchAll');
    final rows = await _client
        .from('settlements')
        .select()
        .order('occurred_at', ascending: false)
        .order('created_at', ascending: false);
    return rows.map(Settlement.fromMap).toList();
  }

  Future<void> add({
    required String fromPersonId,
    required String toPersonId,
    required int amountPaise,
    required DateTime occurredAt,
    required String? note,
  }) async {
    final row = {
      'from_person_id': fromPersonId,
      'to_person_id': toPersonId,
      'amount': amountPaise,
      // UTC with an offset: a local ISO string without one would be read as
      // UTC by Postgres and shift the time.
      'occurred_at': occurredAt.toUtc().toIso8601String(),
      'note': note,
    };
    appLogger.logBlue('SettleUpRepository: insert settlement $row');
    await _client.from('settlements').insert(row);
    appLogger.logGreen('SettleUpRepository: insert ok');
  }

  Future<void> delete(String id) async {
    appLogger.logBlue('SettleUpRepository: delete settlement $id');
    await _client.from('settlements').delete().eq('id', id);
    appLogger.logGreen('SettleUpRepository: delete ok ($id)');
  }
}
