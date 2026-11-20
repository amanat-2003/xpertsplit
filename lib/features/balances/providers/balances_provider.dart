import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_messenger.dart';
import '../models/balance_summary.dart';
import '../models/settled_friends.dart';
import '../repositories/balances_repository.dart';
import '../utils/balances_error_messages.dart';

enum BalancesStatus { idle, loading, loaded, error }

/// Home's balances. Loads once per signed-in user, clears on sign-out, and
/// reloads after an expense or a settlement is saved or deleted.
class BalancesProvider extends ChangeNotifier {
  BalancesProvider(this._repository) {
    _loadSettledExpanded();
  }

  static const String _settledExpandedKey = 'home_settled_expanded';

  final BalancesRepository _repository;

  String? _userId;
  int _expensesRevision = 0;
  int _settlementsRevision = 0;
  int _loadSeq = 0;
  BalancesStatus _status = BalancesStatus.idle;
  BalanceSummary _summary = BalanceSummary.empty;
  List<FriendBalance> _settled = const [];
  bool _settledExpanded = false;

  BalancesStatus get status => _status;
  BalanceSummary get summary => _summary;

  /// Friends you have transacted with whose balance is 0, by name.
  List<FriendBalance> get settled => _settled;

  /// Whether Home's "Settled up" section is open. Remembered between launches.
  bool get settledExpanded => _settledExpanded;

  Future<void> _loadSettledExpanded() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _settledExpanded = prefs.getBool(_settledExpandedKey) ?? false;
      appLogger.logGreen(
        'BalancesProvider: settled section expanded=$_settledExpanded',
      );
      notifyListeners();
    } catch (e) {
      appLogger.logYellow('BalancesProvider: could not read settled pref: $e');
    }
  }

  Future<void> toggleSettledExpanded() async {
    _settledExpanded = !_settledExpanded;
    appLogger.logBlue(
      'BalancesProvider: settled section expanded=$_settledExpanded',
    );
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_settledExpandedKey, _settledExpanded);
    } catch (e) {
      appLogger.logYellow('BalancesProvider: could not save settled pref: $e');
    }
  }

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
      _settled = const [];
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
      final mineFuture = _repository.fetchMine(userId);
      // The settled list is a bonus: if it fails, balances still show.
      final interactionsFuture = _repository
          .fetchInteractions()
          .then<Interactions?>((v) => v)
          .catchError((Object e) {
            appLogger.logYellow(
              'BalancesProvider: settled friends failed: ${e.runtimeType}: $e',
            );
            return null;
          });
      final result = await mineFuture;
      final interactions = await interactionsFuture;
      if (seq != _loadSeq) return; // a newer load or a sign-out took over
      _summary = BalanceSummary.fromRows(result.rows, result.selfId);
      _settled = interactions == null
          ? const []
          : settledFriends(
              selfId: result.selfId,
              interactions: interactions,
              activeIds: {
                for (final f in _summary.owedToYou) f.personId,
                for (final f in _summary.youOwe) f.personId,
              },
            );
      _status = BalancesStatus.loaded;
      appLogger.logGreen(
        'BalancesProvider: loaded owed=${_summary.totalOwed} '
        'owe=${_summary.totalOwe} net=${_summary.net} '
        '(${_summary.owedToYou.length} owe you, ${_summary.youOwe.length} you owe, '
        '${_settled.length} settled)',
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
