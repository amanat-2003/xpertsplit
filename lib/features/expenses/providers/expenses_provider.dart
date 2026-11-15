import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_messenger.dart';
import '../models/expense.dart';
import '../repositories/expenses_repository.dart';
import '../utils/expense_error_messages.dart';

enum ExpensesStatus { idle, loading, loaded, error }

/// The expense list for the Activity tab. Loads once per signed-in user and
/// clears on sign-out, like PeopleProvider.
class ExpensesProvider extends ChangeNotifier {
  ExpensesProvider(this._repository);

  final ExpensesRepository _repository;

  String? _userId;
  ExpensesStatus _status = ExpensesStatus.idle;
  List<Expense> _expenses = const [];
  int _revision = 0;

  /// Goes up whenever an expense was saved or deleted (not on plain loads), so
  /// other providers, like balances, know when to reload.
  int get revision => _revision;

  ExpensesStatus get status => _status;
  List<Expense> get expenses => _expenses;

  /// Called by the ProxyProvider whenever auth changes. Safe to call often.
  void onUserChanged(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    appLogger.logBlue(
      'ExpensesProvider: user changed (signedIn=${userId != null})',
    );
    if (userId == null) {
      _status = ExpensesStatus.idle;
      _expenses = const [];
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

  /// [dataChanged] is true when called right after a save, so listeners that
  /// depend on the expenses (balances) reload once the new list is in.
  Future<void> load({bool dataChanged = false}) async {
    final loadingFor = _userId;
    if (loadingFor == null) return;
    if (_status != ExpensesStatus.loaded) {
      _status = ExpensesStatus.loading;
      notifyListeners();
    }
    try {
      final fetched = await _repository.fetchAll();
      if (_userId != loadingFor) return;
      _expenses = fetched;
      _status = ExpensesStatus.loaded;
      if (dataChanged) _revision++;
      appLogger.logGreen('ExpensesProvider: loaded ${fetched.length} expenses');
    } catch (e) {
      if (_userId != loadingFor) return;
      appLogger.logRed('ExpensesProvider: load failed: ${e.runtimeType}: $e');
      if (_status == ExpensesStatus.loaded) {
        AppMessenger.showError(expenseErrorMessage(e)); // refresh failed
      } else {
        _status = ExpensesStatus.error;
      }
    }
    notifyListeners();
  }

  /// Deletes on the server, then drops it from the list. Returns success.
  Future<bool> delete(Expense expense) async {
    appLogger.logBlue(
      'ExpensesProvider: delete "${expense.reason}" (${expense.id})',
    );
    try {
      await _repository.delete(expense.id);
      _expenses = _expenses.where((e) => e.id != expense.id).toList();
      _revision++;
      appLogger.logGreen('ExpensesProvider: delete succeeded');
      notifyListeners();
      return true;
    } catch (e) {
      appLogger.logRed('ExpensesProvider: delete failed: ${e.runtimeType}: $e');
      AppMessenger.showError(expenseErrorMessage(e));
      return false;
    }
  }
}
