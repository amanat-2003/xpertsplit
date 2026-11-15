import '../../expenses/models/expense.dart';
import '../../settle_up/models/settlement.dart';

/// One row in the Activity list: an expense or a settlement.
sealed class ActivityEntry {
  const ActivityEntry({required this.occurredAt, required this.createdAt});

  final DateTime occurredAt;
  final DateTime createdAt;
}

class ExpenseEntry extends ActivityEntry {
  ExpenseEntry(this.expense)
    : super(occurredAt: expense.occurredAt, createdAt: expense.createdAt);

  final Expense expense;
}

class SettlementEntry extends ActivityEntry {
  SettlementEntry(this.settlement)
    : super(occurredAt: settlement.occurredAt, createdAt: settlement.createdAt);

  final Settlement settlement;
}

/// Expenses and settlements merged, newest first. Same-moment entries fall
/// back to when they were entered, matching how each list is fetched.
List<ActivityEntry> mergeActivity(
  List<Expense> expenses,
  List<Settlement> settlements,
) {
  return [
    for (final e in expenses) ExpenseEntry(e),
    for (final s in settlements) SettlementEntry(s),
  ]..sort((a, b) {
    final byDate = b.occurredAt.compareTo(a.occurredAt);
    return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
  });
}
