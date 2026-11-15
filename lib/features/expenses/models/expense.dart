/// One person's row in an expense: what they paid and what they owe (paise).
class ExpenseSplit {
  const ExpenseSplit({
    required this.personId,
    required this.paid,
    required this.owed,
  });

  final String personId;
  final int paid;
  final int owed;

  factory ExpenseSplit.fromMap(Map<String, dynamic> map) => ExpenseSplit(
    personId: map['person_id'] as String,
    paid: map['paid_amount'] as int,
    owed: map['owed_amount'] as int,
  );

  /// Shape expected by the add_transaction / update_transaction RPCs.
  Map<String, dynamic> toRpc() => {
    'person_id': personId,
    'paid_amount': paid,
    'owed_amount': owed,
  };

  /// Positive = this person is owed money by the others, negative = owes.
  int get net => paid - owed;
}

/// A saved expense (a `transactions` row plus its `splits`).
class Expense {
  const Expense({
    required this.id,
    required this.reason,
    required this.totalPaise,
    required this.occurredAt,
    required this.createdAt,
    required this.link,
    required this.splits,
  });

  final String id;
  final String reason;
  final int totalPaise;
  final DateTime occurredAt;
  final DateTime createdAt;
  final String? link;
  final List<ExpenseSplit> splits;

  factory Expense.fromMap(Map<String, dynamic> map) => Expense(
    id: map['id'] as String,
    reason: map['reason'] as String,
    totalPaise: map['total_amount'] as int,
    occurredAt: DateTime.parse(map['occurred_at'] as String).toLocal(),
    createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    link: map['link'] as String?,
    splits: [
      for (final s in map['splits'] as List<dynamic>)
        ExpenseSplit.fromMap(s as Map<String, dynamic>),
    ],
  );

  /// The split row of [personId], or null if they were not involved.
  ExpenseSplit? splitOf(String personId) {
    for (final s in splits) {
      if (s.personId == personId) return s;
    }
    return null;
  }
}
