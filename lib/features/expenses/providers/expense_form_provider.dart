import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_messenger.dart';
import '../../../core/utils/money.dart';
import '../../people/models/person.dart';
import '../../people/providers/people_provider.dart';
import '../../people/utils/person_name.dart';
import '../models/expense.dart';
import '../models/split_config.dart';
import '../repositories/expenses_repository.dart';
import '../utils/expense_error_messages.dart';
import '../utils/split_calculator.dart';
import 'expenses_provider.dart';

/// One row of the "who paid / who owes" preview under the form.
class PreviewRow {
  const PreviewRow({
    required this.person,
    required this.paid,
    required this.owed,
  });

  final Person person;
  final int paid;
  final int owed;
}

/// All state and rules of the Add/Edit expense form (the screens stay blind to
/// them). Created per screen, so closing the form drops everything.
class ExpenseFormProvider extends ChangeNotifier {
  ExpenseFormProvider({
    required PeopleProvider people,
    required ExpensesProvider expenses,
    required ExpensesRepository repository,
    required Person me,
    this.editing,
  }) : _people = people,
       _expenses = expenses,
       _repository = repository,
       _me = me {
    _participants = [me];
    _singlePayerId = me.id;
    _split = SplitConfig()..addPerson(me.id);
    _timeSource = DateTime.now();
    _date = _timeSource;
    final expense = editing;
    if (expense != null) _loadFrom(expense);
    _recompute();
    appLogger.logBlue(
      'ExpenseForm: opened ${expense == null ? 'ADD' : 'EDIT (${expense.id})'} '
      'with ${_participants.length} participant(s)',
    );
  }

  final PeopleProvider _people;
  final ExpensesProvider _expenses;
  final ExpensesRepository _repository;
  final Person _me;

  /// The expense being edited, or null when adding.
  final Expense? editing;

  late List<Person> _participants;
  late SplitConfig _split;
  late DateTime _date; // only the date part is user-editable
  late DateTime _timeSource; // time of day kept when only the date changes

  String _reason = '';
  String _amountText = '';
  bool _payerIsMulti = false;
  late String _singlePayerId;
  Map<String, int> _multiPaid = {};
  String? _link;

  String? _reasonError;
  String? _amountError;
  bool _isSaving = false;
  bool _dirty = false;

  List<PreviewRow>? _preview;
  String? _splitError;

  // ---- read-only state for the views ------------------------------------

  Person get me => _me;
  List<Person> get participants => List.unmodifiable(_participants);
  List<String> get participantIds => [for (final p in _participants) p.id];
  String get reason => _reason;
  String get amountText => _amountText;
  String? get reasonError => _reasonError;
  String? get amountError => _amountError;
  bool get isSaving => _isSaving;
  bool get isDirty => _dirty;
  bool get isEdit => editing != null;
  String? get link => _link;
  DateTime get date => _date;
  SplitConfig get split => _split;
  bool get payerIsMulti => _payerIsMulti;
  String get singlePayerId => _singlePayerId;
  Map<String, int> get multiPaid => Map.unmodifiable(_multiPaid);

  /// Total in paise, or null while the amount is empty/invalid/zero.
  int? get totalPaise {
    final value = Money.parseHundredths(_amountText);
    return (value == null || value == 0) ? null : value;
  }

  /// Rows for the preview card; null while something is still missing.
  List<PreviewRow>? get preview => _preview;

  /// Why the current split cannot be saved yet, or null when it is fine.
  String? get splitError => _splitError;

  /// "you", a friend's name, or "N people".
  String get payerLabel {
    if (_payerIsMulti) {
      final count = _multiPaid.values.where((v) => v > 0).length;
      return '$count people';
    }
    return _singlePayerId == _me.id ? 'you' : _personName(_singlePayerId);
  }

  String get splitLabel => _split.type.summaryLabel;

  Person? personById(String id) {
    for (final p in _participants) {
      if (p.id == id) return p;
    }
    return null;
  }

  String _personName(String id) => personById(id)?.name ?? 'someone';

  // ---- edits -------------------------------------------------------------

  void setReason(String value) {
    _reason = value;
    _reasonError = null;
    _changed(recompute: false);
  }

  void setAmountText(String value) {
    _amountText = value;
    _amountError = null;
    appLogger.logBlue(
      'ExpenseForm: amount text="$value" -> '
      '${totalPaise == null ? 'invalid/empty' : '${totalPaise!} paise (${Money.format(totalPaise!)})'}',
    );
    _changed();
  }

  void addParticipant(Person person) {
    if (_participants.any((p) => p.id == person.id)) return;
    _participants = [..._participants, person];
    _split.addPerson(person.id);
    if (_payerIsMulti) _multiPaid[person.id] = 0;
    appLogger.logGreen(
      'ExpenseForm: added participant "${person.name}" '
      '(now ${_participants.length}: ${_participants.map((p) => p.name).toList()})',
    );
    _changed();
  }

  /// Removes a friend from the expense. Never removes "Me". If they were the
  /// payer the payer resets to Me; the split recomputes without them.
  void removeParticipant(Person person) {
    if (person.isSelf) return;
    _participants = _participants.where((p) => p.id != person.id).toList();
    _split.removePerson(person.id);

    String? note;
    if (!_payerIsMulti && _singlePayerId == person.id) {
      _singlePayerId = _me.id;
      note = '${person.name} removed. Paid by reset to you';
    } else if (_payerIsMulti) {
      final wasPayer = (_multiPaid[person.id] ?? 0) > 0;
      _multiPaid.remove(person.id);
      if (wasPayer) {
        _payerIsMulti = false;
        _multiPaid = {};
        _singlePayerId = _me.id;
        note = '${person.name} removed. Paid by reset to you';
      }
    }
    appLogger.logYellow(
      'ExpenseForm: removed participant "${person.name}"'
      '${note == null ? '' : ' | $note'} '
      '(now ${_participants.map((p) => p.name).toList()})',
    );
    if (note != null) AppMessenger.showInfo(note);
    _changed();
  }

  /// Adds a brand-new friend through PeopleProvider, then puts them on the
  /// expense. The friend stays in People even if the expense is abandoned.
  Future<bool> addNewFriend(String rawName) async {
    final name = PersonName.normalize(rawName);
    appLogger.logBlue('ExpenseForm: add new friend "$name" requested');
    final error = PersonName.validate(name);
    if (error != null) {
      appLogger.logYellow('ExpenseForm: new friend rejected: $error');
      AppMessenger.showError(error);
      return false;
    }
    if (_people.isNameTaken(name)) {
      appLogger.logYellow(
        'ExpenseForm: new friend rejected: duplicate "$name"',
      );
      AppMessenger.showError(PersonName.duplicateMessage(name));
      return false;
    }
    final ok = await _people.add(name);
    if (!ok) return false;
    final created = _people.people.where(
      (p) => PersonName.key(p.name) == PersonName.key(name),
    );
    if (created.isEmpty) {
      appLogger.logRed(
        'ExpenseForm: friend "$name" saved but not found in list',
      );
      return false;
    }
    addParticipant(created.first);
    return true;
  }

  void setSinglePayer(String personId) {
    _payerIsMulti = false;
    _singlePayerId = personId;
    _multiPaid = {};
    appLogger.logBlue('ExpenseForm: payer = ${_personName(personId)} (single)');
    _changed();
  }

  /// Several payers. Zero entries are dropped; a single remaining payer
  /// becomes the normal single-payer case.
  void setMultiPayers(Map<String, int> paid) {
    final nonZero = {
      for (final e in paid.entries)
        if (e.value > 0) e.key: e.value,
    };
    if (nonZero.length == 1) {
      setSinglePayer(nonZero.keys.first);
      return;
    }
    _payerIsMulti = true;
    _multiPaid = {for (final p in _participants) p.id: nonZero[p.id] ?? 0};
    appLogger.logBlue('ExpenseForm: payers = multiple $nonZero');
    _changed();
  }

  void applySplit(SplitConfig config) {
    _split = config.copy();
    appLogger.logGreen(
      'ExpenseForm: split applied type=${_split.type.name} '
      'selected=${_split.selected} exact=${_split.exact} '
      'percent=${_split.percent} shares=${_split.shares}',
    );
    _changed();
  }

  void setDate(DateTime picked) {
    _date = DateTime(picked.year, picked.month, picked.day);
    appLogger.logBlue('ExpenseForm: date = $_date');
    _changed(recompute: false);
  }

  void setLink(String? value) {
    final trimmed = value?.trim();
    _link = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    appLogger.logBlue('ExpenseForm: link = ${_link ?? '(cleared)'}');
    _changed(recompute: false);
  }

  // ---- save / delete -----------------------------------------------------

  /// Validates and saves. Returns true when the form can close.
  Future<bool> submit() async {
    if (_isSaving) return false;
    appLogger.logBlue('ExpenseForm: ✓ pressed, validating');

    final reason = PersonName.normalize(_reason);
    final total = totalPaise;

    _reasonError = reason.isEmpty ? 'Enter a reason' : null;
    _amountError = total == null ? 'Enter an amount greater than 0' : null;
    if (_reasonError != null || _amountError != null) {
      appLogger.logYellow(
        'ExpenseForm: blocked | reasonError=$_reasonError amountError=$_amountError',
      );
      notifyListeners();
      return false;
    }
    if (_participants.length < 2) {
      return _blocked('Add at least one friend to split with');
    }

    final paid = _paidMap(total!);
    final paidError = SplitCalculator.validatePaid(total, paid);
    if (paidError != null) return _blocked(paidError);

    final owedResult = SplitCalculator.computeOwed(
      total: total,
      config: _split,
      participantIds: participantIds,
    );
    if (owedResult.error != null) return _blocked(owedResult.error!);

    final splits = SplitCalculator.buildSplits(
      participantIds: participantIds,
      paid: paid,
      owed: owedResult.owed!,
    );
    final occurredAt = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _timeSource.hour,
      _timeSource.minute,
      _timeSource.second,
    );

    _isSaving = true;
    notifyListeners();
    try {
      final existing = editing;
      if (existing == null) {
        await _repository.add(
          reason: reason,
          totalPaise: total,
          occurredAt: occurredAt,
          link: _link,
          splits: splits,
        );
      } else {
        await _repository.update(
          id: existing.id,
          reason: reason,
          totalPaise: total,
          occurredAt: occurredAt,
          link: _link,
          splits: splits,
        );
      }
      appLogger.logGreen('ExpenseForm: saved "$reason" ${Money.format(total)}');
      AppMessenger.showInfo(isEdit ? 'Expense updated' : 'Expense added');
      unawaited(_expenses.load(dataChanged: true));
      return true;
    } catch (e) {
      appLogger.logRed('ExpenseForm: save failed: ${e.runtimeType}: $e');
      AppMessenger.showError(expenseErrorMessage(e));
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteExpense() async {
    final expense = editing;
    if (expense == null || _isSaving) return false;
    _isSaving = true;
    notifyListeners();
    final ok = await _expenses.delete(expense);
    if (ok) AppMessenger.showInfo('Expense deleted');
    _isSaving = false;
    notifyListeners();
    return ok;
  }

  // ---- internals ---------------------------------------------------------

  bool _blocked(String message) {
    appLogger.logYellow('ExpenseForm: blocked | $message');
    AppMessenger.showError(message);
    return false;
  }

  Map<String, int> _paidMap(int total) => _payerIsMulti
      ? {
          for (final e in _multiPaid.entries)
            if (e.value > 0) e.key: e.value,
        }
      : {_singlePayerId: total};

  void _changed({bool recompute = true}) {
    _dirty = true;
    if (recompute) _recompute();
    notifyListeners();
  }

  /// Refreshes the preview card and the "split not valid yet" reason.
  void _recompute() {
    final total = totalPaise;
    if (total == null || _participants.length < 2) {
      _preview = null;
      _splitError = null;
      return;
    }
    final paid = _paidMap(total);
    final paidError = SplitCalculator.validatePaid(total, paid);
    final owedResult = SplitCalculator.computeOwed(
      total: total,
      config: _split,
      participantIds: participantIds,
    );
    _splitError = paidError ?? owedResult.error;
    if (_splitError != null) {
      _preview = null;
      return;
    }
    _preview = [
      for (final p in _participants)
        if ((paid[p.id] ?? 0) > 0 || (owedResult.owed![p.id] ?? 0) > 0)
          PreviewRow(
            person: p,
            paid: paid[p.id] ?? 0,
            owed: owedResult.owed![p.id] ?? 0,
          ),
    ];
  }

  void _loadFrom(Expense expense) {
    _reason = expense.reason;
    _amountText = Money.plain(expense.totalPaise);
    _link = expense.link;
    _timeSource = expense.occurredAt;
    _date = expense.occurredAt;

    // Me first, then the others: biggest owed first so the extra paisa of an
    // equal split lands on the same people again after editing.
    final others = <Person>[];
    for (final s in expense.splits) {
      final match = _people.people.where((p) => p.id == s.personId);
      if (match.isNotEmpty && !match.first.isSelf) others.add(match.first);
    }
    others.sort((a, b) {
      final byOwed = (expense.splitOf(b.id)?.owed ?? 0).compareTo(
        expense.splitOf(a.id)?.owed ?? 0,
      );
      return byOwed != 0
          ? byOwed
          : PersonName.key(a.name).compareTo(PersonName.key(b.name));
    });
    _participants = [_me, ...others];

    final payers = [
      for (final s in expense.splits)
        if (s.paid > 0) s,
    ];
    if (payers.length == 1 && payers.first.paid == expense.totalPaise) {
      _singlePayerId = payers.first.personId;
    } else {
      _payerIsMulti = true;
      _multiPaid = {
        for (final p in _participants) p.id: expense.splitOf(p.id)?.paid ?? 0,
      };
    }
    _split = SplitCalculator.inferConfig(expense, participantIds);
  }
}
