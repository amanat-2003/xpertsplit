import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_messenger.dart';
import '../models/settlement.dart';
import '../repositories/settle_up_repository.dart';
import '../utils/settle_error_messages.dart';

enum SettlementsStatus { idle, loading, loaded, error }

/// Saves and deletes settlements, and holds the list for the Activity tab.
/// App-wide (like ExpensesProvider): loads once per signed-in user, clears on
/// sign-out. Home's BalancesProvider watches [revision] to reload; Person
/// detail reloads itself explicitly after the screen pops.
class SettleUpProvider extends ChangeNotifier {
  SettleUpProvider(this._repository);

  final SettleUpRepository _repository;

  String? _userId;
  SettlementsStatus _status = SettlementsStatus.idle;
  List<Settlement> _settlements = const [];
  bool _isSaving = false;
  int _revision = 0;

  SettlementsStatus get status => _status;
  List<Settlement> get settlements => _settlements;
  bool get isSaving => _isSaving;

  /// Goes up whenever a settlement was saved or deleted (not on plain loads),
  /// so other providers know to reload.
  int get revision => _revision;

  /// Called by the ProxyProvider whenever auth changes. Safe to call often.
  void onUserChanged(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    appLogger.logBlue(
      'SettleUpProvider: user changed (signedIn=${userId != null})',
    );
    if (userId == null) {
      _status = SettlementsStatus.idle;
      _settlements = const [];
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
    // Keep the list visible during a refresh; shimmer only on first load.
    if (_status != SettlementsStatus.loaded) {
      _status = SettlementsStatus.loading;
      notifyListeners();
    }
    try {
      final fetched = await _repository.fetchAll();
      if (_userId != loadingFor) return;
      _settlements = fetched;
      _status = SettlementsStatus.loaded;
      appLogger.logGreen(
        'SettleUpProvider: loaded ${fetched.length} settlements',
      );
    } catch (e) {
      if (_userId != loadingFor) return;
      appLogger.logRed('SettleUpProvider: load failed: ${e.runtimeType}: $e');
      if (_status == SettlementsStatus.loaded) {
        AppMessenger.showError(settleErrorMessage(e)); // refresh failed
      } else {
        _status = SettlementsStatus.error;
      }
    }
    notifyListeners();
  }

  /// Returns true on success; on failure shows a Snackbar and returns false.
  Future<bool> add({
    required String fromPersonId,
    required String toPersonId,
    required int amountPaise,
    required DateTime occurredAt,
    required String? note,
  }) async {
    if (_isSaving) return false;
    _isSaving = true;
    notifyListeners();
    appLogger.logBlue(
      'SettleUpProvider: saving $amountPaise paise '
      '$fromPersonId -> $toPersonId',
    );
    try {
      await _repository.add(
        fromPersonId: fromPersonId,
        toPersonId: toPersonId,
        amountPaise: amountPaise,
        occurredAt: occurredAt,
        note: note,
      );
      _revision++;
      appLogger.logGreen('SettleUpProvider: saved (revision=$_revision)');
      // Refresh the Activity list in the background; the save already worked.
      unawaited(load());
      return true;
    } catch (e) {
      appLogger.logRed('SettleUpProvider: save failed: ${e.runtimeType}: $e');
      AppMessenger.showError(settleErrorMessage(e));
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Deletes on the server, then drops it from the list. Returns success;
  /// on failure shows a Snackbar and returns false.
  Future<bool> delete(String settlementId) async {
    appLogger.logBlue('SettleUpProvider: deleting $settlementId');
    try {
      await _repository.delete(settlementId);
      _settlements = _settlements.where((s) => s.id != settlementId).toList();
      _revision++;
      appLogger.logGreen('SettleUpProvider: deleted (revision=$_revision)');
      notifyListeners();
      return true;
    } catch (e) {
      appLogger.logRed('SettleUpProvider: delete failed: ${e.runtimeType}: $e');
      AppMessenger.showError(settleErrorMessage(e));
      return false;
    }
  }
}
