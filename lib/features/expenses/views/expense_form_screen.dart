import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_router.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_messenger.dart';
import '../../../core/utils/money.dart';
import '../../people/models/person.dart';
import '../../people/providers/people_provider.dart';
import '../../people/utils/person_name.dart';
import '../models/expense.dart';
import '../models/split_config.dart';
import '../providers/expense_form_provider.dart';
import '../providers/expenses_provider.dart';
import '../providers/split_draft.dart';
import '../repositories/expenses_repository.dart';
import '../utils/people_search.dart';
import 'payers_screen.dart';
import 'split_screen.dart';
import 'widgets/discard_dialog.dart';
import 'widgets/expense_bottom_bar.dart';
import 'widgets/expense_form_body.dart';
import 'widgets/participant_suggestions.dart';
import 'widgets/participants_field.dart';
import 'widgets/payer_sheet.dart';

/// Opens the form (new expense when [expense] is null). Needs the "Me" row, so
/// it waits politely if the account is still being set up.
void openExpenseForm(BuildContext context, {Expense? expense}) {
  final hasSelf = context.read<PeopleProvider>().people.any((p) => p.isSelf);
  appLogger.logOrange(
    'Open expense form: ${expense == null ? 'ADD' : 'EDIT ${expense.id}'} '
    '(selfRowReady=$hasSelf)',
  );
  if (!hasSelf) {
    AppMessenger.showError(
      'Still setting up your account. Try again in a moment',
    );
    return;
  }
  context.push(AppRoutes.expense, extra: expense);
}

class ExpenseFormScreen extends StatelessWidget {
  const ExpenseFormScreen({super.key, this.expense});

  final Expense? expense;

  @override
  Widget build(BuildContext context) {
    final people = context.read<PeopleProvider>();
    final me = people.people.where((p) => p.isSelf);
    if (me.isEmpty) {
      return const Scaffold(body: Center(child: Text('Account not ready yet')));
    }
    return ChangeNotifierProvider(
      create: (_) => ExpenseFormProvider(
        people: people,
        expenses: context.read<ExpensesProvider>(),
        repository: ExpensesRepository(),
        me: me.first,
        editing: expense,
      ),
      child: const _ExpenseFormView(),
    );
  }
}

class _ExpenseFormView extends StatefulWidget {
  const _ExpenseFormView();

  @override
  State<_ExpenseFormView> createState() => _ExpenseFormViewState();
}

class _ExpenseFormViewState extends State<_ExpenseFormView> {
  late final ExpenseFormProvider _form = context.read<ExpenseFormProvider>();
  late final TextEditingController _reason = TextEditingController(
    text: _form.reason,
  );
  late final TextEditingController _amount = TextEditingController(
    text: _form.amountText,
  );
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  String _query = '';
  List<Person> _results = const [];
  int _lastParticipantCount = 0;

  @override
  void initState() {
    super.initState();
    _lastParticipantCount = _form.participants.length;
    _searchFocus.addListener(_onSearchFocusChanged);
    _form.addListener(_onFormChanged);
  }

  @override
  void dispose() {
    _searchFocus.removeListener(_onSearchFocusChanged);
    _form.removeListener(_onFormChanged);
    _reason.dispose();
    _amount.dispose();
    _search.dispose();
    _searchFocus.dispose();
    // _form is owned (and disposed) by its ChangeNotifierProvider.
    super.dispose();
  }

  // ---- search ------------------------------------------------------------

  /// The friend list is visible while the field has focus (empty = browse
  /// everyone, typed = filter) or while there is text.
  bool get _showFriendList => _query.isNotEmpty || _searchFocus.hasFocus;

  void _onSearchFocusChanged() {
    appLogger.logBlue(
      'ExpenseForm: friend field focus=${_searchFocus.hasFocus}',
    );
    _refresh();
  }

  /// Chips removed/added elsewhere: the list of addable friends changes.
  void _onFormChanged() {
    final count = _form.participants.length;
    if (count == _lastParticipantCount) return;
    _lastParticipantCount = count;
    _refresh();
  }

  void _onQueryChanged(String text) => _refresh(text: text);

  void _refresh({String? text}) {
    if (!mounted) return;
    final people = context.read<PeopleProvider>();
    final taken = _form.participantIds.toSet();
    final candidates = [
      for (final p in people.people)
        if (!p.isSelf && !taken.contains(p.id)) p,
    ];
    final raw = text ?? _search.text;
    final normalized = PersonName.normalize(raw);
    setState(() {
      _query = normalized;
      _results = normalized.isEmpty
          ? (_searchFocus.hasFocus
                ? PeopleSearch.all(candidates)
                : const <Person>[])
          : PeopleSearch.filter(candidates, raw);
    });
  }

  void _clearSearch() {
    _search.clear();
    _refresh(text: '');
  }

  /// "Done": leave the friend list without picking anyone.
  void _leaveFriendList() {
    HapticFeedback.selectionClick();
    appLogger.logBlue('ExpenseForm: friend list "Done" pressed');
    _search.clear();
    _searchFocus.unfocus();
    _refresh(text: '');
  }

  Person? _exactMatch() {
    if (_query.isEmpty) return null;
    final key = PersonName.key(_query);
    for (final p in context.read<PeopleProvider>().people) {
      if (PersonName.key(p.name) == key) return p;
    }
    return null;
  }

  void _pick(Person person) {
    HapticFeedback.selectionClick();
    appLogger.logBlue('ExpenseForm: suggestion tapped "${person.name}"');
    _form.addParticipant(person);
    _clearSearch();
  }

  Future<void> _addNew() async {
    HapticFeedback.lightImpact();
    final name = _query;
    appLogger.logBlue('ExpenseForm: "Add as new friend" tapped for "$name"');
    final ok = await _form.addNewFriend(name);
    if (ok && mounted) _clearSearch();
  }

  void _onSearchSubmitted(String text) {
    // Enter on the keyboard: pick the single match, otherwise do nothing.
    if (_results.length == 1) _pick(_results.first);
  }

  // ---- payer / split -----------------------------------------------------

  Future<void> _pickPayer() async {
    HapticFeedback.selectionClick();
    FocusScope.of(context).unfocus();
    appLogger.logBlue('ExpenseForm: "Paid by" pressed');
    if (_form.participants.length < 2) {
      AppMessenger.showError('Add a friend first');
      return;
    }
    final choice = await showPayerSheet(context, _form);
    if (choice == null || !mounted) {
      appLogger.logBlue('ExpenseForm: payer sheet dismissed');
      return;
    }
    if (!choice.isMultiple) {
      _form.setSinglePayer(choice.personId!);
      return;
    }
    final total = _form.totalPaise;
    if (total == null) {
      AppMessenger.showError('Enter the amount first');
      return;
    }
    final result = await Navigator.of(context).push<Map<String, int>>(
      MaterialPageRoute(
        builder: (_) => PayersScreen(
          people: _form.participants,
          totalPaise: total,
          initial: _form.payerIsMulti ? _form.multiPaid : const {},
        ),
      ),
    );
    if (result == null) {
      appLogger.logBlue('ExpenseForm: multiple payers discarded');
      return;
    }
    _form.setMultiPayers(result);
  }

  Future<void> _pickSplit() async {
    HapticFeedback.selectionClick();
    FocusScope.of(context).unfocus();
    appLogger.logBlue('ExpenseForm: "split" pressed');
    final total = _form.totalPaise;
    if (total == null) {
      AppMessenger.showError('Enter the amount first');
      return;
    }
    if (_form.participants.length < 2) {
      AppMessenger.showError('Add a friend first');
      return;
    }
    final result = await Navigator.of(context).push<SplitConfig>(
      MaterialPageRoute(
        builder: (_) => SplitScreen(
          draft: SplitDraft(
            initial: _form.split,
            totalPaise: total,
            participants: _form.participants,
          ),
        ),
      ),
    );
    if (result == null) {
      appLogger.logBlue('ExpenseForm: split screen closed without applying');
      return;
    }
    _form.applySplit(result);
  }

  // ---- save / delete / back ----------------------------------------------

  Future<void> _submit() async {
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    final ok = await _form.submit();
    if (ok && mounted) context.pop();
  }

  Future<void> _delete() async {
    HapticFeedback.selectionClick();
    appLogger.logBlue('ExpenseForm: delete icon pressed');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this expense?'),
        content: Text(
          '"${_form.editing!.reason}" (${Money.format(_form.editing!.totalPaise)}) '
          "will be removed. This can't be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      appLogger.logBlue('ExpenseForm: delete cancelled');
      return;
    }
    final ok = await _form.deleteExpense();
    if (ok) {
      HapticFeedback.mediumImpact();
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Selector<ExpenseFormProvider, bool>(
      selector: (_, form) => form.isDirty,
      builder: (context, dirty, child) => PopScope(
        // Back / system gesture: ask first, but only if something was changed.
        canPop: !dirty,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          appLogger.logBlue('ExpenseForm: back with unsaved changes');
          final discard = await confirmDiscard(
            context,
            title: _form.isEdit ? 'Discard changes?' : 'Discard this expense?',
          );
          appLogger.logBlue('ExpenseForm: discard confirmed=$discard');
          if (discard && context.mounted) context.pop();
        },
        child: child!,
      ),
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(LucideIcons.arrowLeft),
            onPressed: () {
              appLogger.logBlue('ExpenseForm: back arrow pressed');
              Navigator.of(context).maybePop();
            },
          ),
          title: Text(_form.isEdit ? 'Edit expense' : 'Add expense'),
          actions: [
            Selector<ExpenseFormProvider, bool>(
              selector: (_, form) => form.isSaving,
              builder: (context, saving, _) => Row(
                children: [
                  if (_form.isEdit)
                    PopupMenuButton<String>(
                      tooltip: 'More',
                      enabled: !saving,
                      icon: const Icon(LucideIcons.moreVertical),
                      onSelected: (value) {
                        if (value == 'delete') _delete();
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(LucideIcons.trash2, color: scheme.error),
                              const SizedBox(width: 12),
                              Text(
                                'Delete expense',
                                style: TextStyle(color: scheme.error),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  if (saving)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    )
                  else
                    IconButton(
                      tooltip: 'Save',
                      onPressed: _submit,
                      icon: const Icon(LucideIcons.check),
                    ),
                ],
              ),
            ),
          ],
        ),
        // The Column shrinks with the keyboard, so the bottom bar rides on
        // top of it instead of being hidden.
        body: Column(
          // Stretch so the chip row and bottom bar span the full width
          // instead of being shrink-wrapped and centred.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ParticipantsField(
              controller: _search,
              focusNode: _searchFocus,
              onChanged: _onQueryChanged,
              onSubmitted: _onSearchSubmitted,
              onDone: _leaveFriendList,
              // Adding: start by choosing who it's with. Editing: don't pop
              // the keyboard over an existing expense.
              autofocus: !_form.isEdit,
            ),
            Expanded(
              child: !_showFriendList
                  ? ExpenseFormBody(
                      reasonController: _reason,
                      amountController: _amount,
                      onPickPayer: _pickPayer,
                      onPickSplit: _pickSplit,
                    )
                  : Builder(
                      builder: (context) {
                        final exact = _exactMatch();
                        return ParticipantSuggestions(
                          query: _query,
                          results: _results,
                          existingExactMatch: exact,
                          exactMatchAlreadyAdded:
                              exact != null &&
                              (exact.isSelf ||
                                  _form.participantIds.contains(exact.id)),
                          onPick: _pick,
                          onAddNew: _addNew,
                        );
                      },
                    ),
            ),
            ExpenseBottomBar(onSave: _submit),
          ],
        ),
      ),
    );
  }
}
