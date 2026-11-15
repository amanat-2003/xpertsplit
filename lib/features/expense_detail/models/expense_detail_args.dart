import '../../expenses/models/expense.dart';

/// What the detail route needs. [expense] is only the first frame -- the
/// screen always prefers the live copy in ExpensesProvider (see its doc).
class ExpenseDetailArgs {
  const ExpenseDetailArgs({
    required this.expenseId,
    this.expense,
    this.heroTag,
    this.friendName,
    this.pairAmountPaise,
    this.friendOwesYou,
  });

  final String expenseId;
  final Expense? expense;

  /// Set only when opened from an Activity row (the Hero source).
  final String? heroTag;

  /// Set only when opened from Person detail: this expense's slice between you
  /// and [friendName] (positive paise; [friendOwesYou] gives the direction).
  final String? friendName;
  final int? pairAmountPaise;
  final bool? friendOwesYou;

  bool get fromPersonDetail =>
      friendName != null && pairAmountPaise != null && friendOwesYou != null;
}
