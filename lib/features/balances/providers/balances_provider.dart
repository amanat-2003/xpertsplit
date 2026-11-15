import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_messenger.dart';
import '../models/balance_summary.dart';
import '../repositories/balances_repository.dart';
import '../utils/balances_error_messages.dart';

enum BalancesStatus { idle, loading, loaded, error }

/// Home's balances. Loads once per signed-in user, clears on sign-out, and
/// reloads after an expense or a settlement is saved or deleted.
class BalancesProvider extends ChangeNotifier {
  BalancesProvider(this._repository);

  final BalancesRepository _repository;

  String? _userId;
  int _expensesRevision = 0;
  int _settlementsRevision = 0;
  int _loadSeq = 0;
  BalancesStatus _status = BalancesStatus.idle;
  BalanceSummary _summary = BalanceSummary.empty;

  BalancesStatus get status => _status;
  BalanceSummary get summary => _summary;

  /// Called by the ProxyProvider whenever auth changes. Safe to call often.
  void onUserChanged(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    appLogger.logBlue(
      'BalancesProvider: user changed (signedIn=${userId != null})',
    );
    if (userId == null) {
      _loadSeq++; // drop any load still in flight
      _status = BalancesStatus.idle;
      _summary = BalanceSummary.empty;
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

  /// Called by the ProxyProvider on every ExpensesProvider notification; only
  /// a changed revision (expense saved or deleted) triggers a reload.
  void onExpensesRevision(int revision) {
    if (revision == _expensesRevision) return;
    _expensesRevision = revision;
    appLogger.logBlue('BalancesProvider: expenses changed, reloading');
    scheduleMicrotask(load);
  }

  /// Same idea for settlements: a changed revision (saved or deleted)
  /// triggers a reload.
  void onSettlementsRevision(int revision) {
    if (revision == _settlementsRevision) return;
    _settlementsRevision = revision;
    appLogger.logBlue('BalancesProvider: settlements changed, reloading');
    scheduleMicrotask(load);
  }

  Future<void> load() async {
    final userId = _userId;
    if (userId == null) return;
    final seq = ++_loadSeq;
    // Keep the data visible during a refresh; shimmer only on first load.
    if (_status != BalancesStatus.loaded) {
      _status = BalancesStatus.loading;
      notifyListeners();
    }
    try {
      final result = await _repository.fetchMine(userId);
      if (seq != _loadSeq) return; // a newer load or a sign-out took over
      _summary = BalanceSummary.fromRows(result.rows, result.selfId);
      _status = BalancesStatus.loaded;
      appLogger.logGreen(
        'BalancesProvider: loaded owed=${_summary.totalOwed} '
        'owe=${_summary.totalOwe} net=${_summary.net} '
        '(${_summary.owedToYou.length} owe you, ${_summary.youOwe.length} you owe)',
      );
    } catch (e) {
      if (seq != _loadSeq) return;
      appLogger.logRed('BalancesProvider: load failed: ${e.runtimeType}: $e');
      if (_status == BalancesStatus.loaded) {
        AppMessenger.showError(balancesErrorMessage(e)); // refresh failed
      } else {
        _status = BalancesStatus.error;
      }
    }
    notifyListeners();
  }
}
