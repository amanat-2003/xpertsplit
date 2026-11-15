import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_logger.dart';
import '../models/person.dart';

/// The only class that does CRUD on the `people` table.
/// (The "Me" row is created by AuthRepository.ensureSelfPerson.)
class PeopleRepository {
  SupabaseClient get _client => Supabase.instance.client;

  Future<List<Person>> fetchAll() async {
    appLogger.logBlue('PeopleRepository: fetchAll');
    final rows = await _client.from('people').select('id, name, is_self');
    return rows.map(Person.fromMap).toList();
  }

  Future<Person> add(String name) async {
    appLogger.logBlue('PeopleRepository: add($name)');
    final row = await _client
        .from('people')
        .insert({'name': name})
        .select('id, name, is_self')
        .single();
    return Person.fromMap(row);
  }

  Future<Person> rename(String id, String name) async {
    appLogger.logBlue('PeopleRepository: rename($id -> $name)');
    final row = await _client
        .from('people')
        .update({'name': name})
        .eq('id', id)
        .select('id, name, is_self')
        .single();
    return Person.fromMap(row);
  }

  Future<void> delete(String id) async {
    appLogger.logBlue('PeopleRepository: delete($id)');
    await _client.from('people').delete().eq('id', id);
  }
}
