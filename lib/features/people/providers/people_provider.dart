import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_messenger.dart';
import '../models/person.dart';
import '../repositories/people_repository.dart';
import '../utils/people_error_messages.dart';
import '../utils/person_name.dart';

enum PeopleStatus { idle, loading, loaded, error }

/// Holds the people list in memory (sorted A-Z). Loads once per signed-in user
/// and clears on sign-out so one account's friends never show for another.
class PeopleProvider extends ChangeNotifier {
  PeopleProvider(this._repository);

  final PeopleRepository _repository;

  String? _userId;
  PeopleStatus _status = PeopleStatus.idle;
  List<Person> _people = const [];
  bool _isSaving = false;
  bool _retriedForSelf = false;

  PeopleStatus get status => _status;
  List<Person> get people => _people;
  bool get isSaving => _isSaving;

  /// Called by the ProxyProvider whenever auth changes. Safe to call often.
  void onUserChanged(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _retriedForSelf = false;
    appLogger.logBlue('PeopleProvider: user changed (signedIn=${userId != null})');
    if (userId == null) {
      _status = PeopleStatus.idle;
      _people = const [];
    }
    // Runs inside build(), so notify/load after it.
    scheduleMicrotask(() {
      if (userId == null) {
        notifyListeners();
      } else {
        load();
      }
    });
  }

  Future<void> load() async {
    final loadingFor = _userId;
    if (loadingFor == null) return;
    // Keep the list visible during a pull-to-refresh; shimmer only on first load.
    if (_status != PeopleStatus.loaded) {
      _status = PeopleStatus.loading;
      notifyListeners();
    }
    try {
      final fetched = await _repository.fetchAll();
      if (_userId != loadingFor) return; // user changed while fetching
      _people = _sorted(fetched);
      _status = PeopleStatus.loaded;
      appLogger.logGreen('PeopleProvider: loaded ${_people.length} people');
      _retrySelfOnce();
    } catch (e) {
      if (_userId != loadingFor) return;
      appLogger.logRed('PeopleProvider: load failed: ${e.runtimeType}: $e');
      if (_status == PeopleStatus.loaded) {
        AppMessenger.showError(peopleErrorMessage(e)); // refresh failed
      } else {
        _status = PeopleStatus.error;
      }
    }
    notifyListeners();
  }

  /// Right after sign-up, ensureSelfPerson runs in parallel with the first
  /// load, so the "Me" row may be missing. Reload once to pick it up.
  void _retrySelfOnce() {
    if (_retriedForSelf || _people.any((p) => p.isSelf)) return;
    _retriedForSelf = true;
    appLogger.logYellow('PeopleProvider: no self row yet, reloading in 1.5s');
    Future<void>.delayed(const Duration(milliseconds: 1500), load);
  }

  /// True if another person already has this name (case-insensitive).
  bool isNameTaken(String name, {String? exceptId}) {
    final key = PersonName.key(name);
    return _people.any(
      (p) => p.id != exceptId && PersonName.key(p.name) == key,
    );
  }

  Future<bool> add(String name) => _save(
    name: name,
    action: () async => _insert(await _repository.add(name)),
    label: 'add',
  );

  Future<bool> rename(Person person, String name) => _save(
    name: name,
    action: () async {
      final updated = await _repository.rename(person.id, name);
      _replace(updated);
    },
    label: 'rename',
  );

  Future<bool> delete(Person person) => _save(
    name: person.name,
    action: () async {
      await _repository.delete(person.id);
      _people = _people.where((p) => p.id != person.id).toList();
    },
    label: 'delete',
  );

  /// Wraps a write with saving state, logging and a friendly error Snackbar.
  Future<bool> _save({
    required String name,
    required Future<void> Function() action,
    required String label,
  }) async {
    _isSaving = true;
    notifyListeners();
    try {
      await action();
      appLogger.logGreen('PeopleProvider: $label succeeded');
      return true;
    } catch (e) {
      appLogger.logRed('PeopleProvider: $label failed: ${e.runtimeType}: $e');
      AppMessenger.showError(peopleErrorMessage(e, name: name));
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void _insert(Person person) => _people = _sorted([..._people, person]);

  void _replace(Person updated) => _people = _sorted([
    for (final p in _people) p.id == updated.id ? updated : p,
  ]);

  List<Person> _sorted(List<Person> list) => [...list]
    ..sort(
      (a, b) => PersonName.key(a.name).compareTo(PersonName.key(b.name)),
    );
}
