import 'package:flutter/foundation.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_messenger.dart';
import '../../balances/models/balance_pair.dart';
import '../models/history_entry.dart';
import '../repositories/person_detail_repository.dart';
import '../utils/person_detail_error_messages.dart';

enum PersonDetailStatus { loading, loaded, error }

/// Everything shown on one person's detail screen: the current pairwise
/// balance with them and the shared history. Created fresh per screen (not
/// registered app-wide like BalancesProvider/ExpensesProvider), loads once,
/// supports pull-to-refresh, and is simply discarded when the screen closes.
/// Deliberately does not listen to the expenses revision counter -- see the
/// Person detail design notes in docs/WORK_DONE_TILL_NOW.md.
class PersonDetailProvider extends ChangeNotifier {
  PersonDetailProvider(
    this._repository, {
    required this.userId,
    required this.friendId,
    required this.friendName,
  });

  final PersonDetailRepository _repository;
  final String userId;
  final String friendId;
  final String friendName;

  PersonDetailStatus _status = PersonDetailStatus.loading;
  // Positive: the friend owes you. Negative: you owe the friend. 0: settled.
  int _net = 0;
  // The resolved "Me" people.id, needed by Settle up. Empty until loaded.
  String _selfId = '';
  List<HistoryEntry> _history = const [];
  int _loadSeq = 0;

  PersonDetailStatus get status => _status;
  int get net => _net;
  String get selfId => _selfId;
  List<HistoryEntry> get history => _history;

  Future<void> load() async {
    final seq = ++_loadSeq;
    // Keep data visible during a pull-to-refresh; shimmer only on first load.
    if (_status != PersonDetailStatus.loaded) {
      _status = PersonDetailStatus.loading;
      notifyListeners();
    }
    appLogger.logBlue(
      'PersonDetailProvider: load for friend=$friendId ($friendName)',
    );
    try {
      final result = await _repository.fetchFor(userId, friendId, friendName);
      if (seq != _loadSeq) return; // a newer load took over
      _selfId = result.selfId;
      _net = _netFrom(result.summary, result.selfId);
      _history = result.history;
      _status = PersonDetailStatus.loaded;
      appLogger.logGreen(
        'PersonDetailProvider: loaded net=$_net (${_history.length} history '
        'rows)',
      );
    } catch (e) {
      if (seq != _loadSeq) return;
      appLogger.logRed(
        'PersonDetailProvider: load failed: ${e.runtimeType}: $e',
      );
      if (_status == PersonDetailStatus.loaded) {
        AppMessenger.showError(personDetailErrorMessage(e)); // refresh failed
      } else {
        _status = PersonDetailStatus.error;
      }
    }
    notifyListeners();
  }

  // [selfId] must be the resolved "self person" id (PersonDetailRepository's
  // result.selfId), not the raw auth user id in [userId] -- pair_balances_named
  // rows are keyed by people.id, which is a different id from auth.users.id.
  int _netFrom(BalancePair? pair, String selfId) {
    if (pair == null) return 0;
    return pair.creditorId == selfId ? pair.amount : -pair.amount;
  }
}
