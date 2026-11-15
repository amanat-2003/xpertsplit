/// One row in Person detail's history list: either a shared expense or a
/// direct settlement between "Me" and this one friend. Sorted by
/// [occurredAt], newest first.
sealed class HistoryEntry {
  const HistoryEntry({required this.occurredAt});

  final DateTime occurredAt;
}

/// A shared expense. [pairAmountPaise] is this transaction's own pairwise
/// slice between you and the friend (always positive, the same proportional
/// allocation `pair_balances` uses) -- not your whole-transaction position,
/// which can involve other people and would be misleading here.
class TransactionHistoryEntry extends HistoryEntry {
  const TransactionHistoryEntry({
    required super.occurredAt,
    required this.transactionId,
    required this.reason,
    required this.totalPaise,
    required this.pairAmountPaise,
    required this.friendOwesYou,
    required this.payerText,
  });

  final String transactionId;
  final String reason;
  final int totalPaise;

  /// Always positive, in paise.
  final int pairAmountPaise;

  /// true: the friend owes you this slice. false: you owe the friend.
  final bool friendOwesYou;

  /// "You paid", "Rahul paid", "2 people paid", etc.
  final String payerText;

  factory TransactionHistoryEntry.fromRow(
    Map<String, dynamic> row, {
    required String selfId,
    required String friendId,
    required String friendName,
  }) {
    final creditorId = row['creditor_id'] as String;
    final payerRows = (row['payers'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final payerIds = [for (final p in payerRows) p['person_id'] as String];

    final String payerText;
    if (payerIds.length == 1 && payerIds.first == selfId) {
      payerText = 'You paid';
    } else if (payerIds.length == 1 && payerIds.first == friendId) {
      payerText = '$friendName paid';
    } else if (payerIds.length <= 1) {
      // A third person (outside this pair) covered it entirely.
      payerText = 'Someone else paid';
    } else {
      payerText = '${payerIds.length} people paid';
    }

    return TransactionHistoryEntry(
      occurredAt: DateTime.parse(row['occurred_at'] as String).toLocal(),
      transactionId: row['transaction_id'] as String,
      reason: row['reason'] as String,
      totalPaise: (row['total_amount'] as num).toInt(),
      pairAmountPaise: (row['amount'] as num).toInt(),
      friendOwesYou: creditorId == selfId,
      payerText: payerText,
    );
  }
}

/// A direct repayment ("You paid Rahul ₹200 in cash"). Shown in a neutral
/// colour -- it resolves a debt, it isn't a new one.
class SettlementHistoryEntry extends HistoryEntry {
  const SettlementHistoryEntry({
    required super.occurredAt,
    required this.settlementId,
    required this.amountPaise,
    required this.selfPaid,
    required this.note,
  });

  final String settlementId;

  /// Always positive, in paise.
  final int amountPaise;

  /// true: you paid the friend. false: the friend paid you.
  final bool selfPaid;
  final String? note;

  factory SettlementHistoryEntry.fromRow(
    Map<String, dynamic> row, {
    required String selfId,
  }) {
    final fromId = row['from_person_id'] as String;
    return SettlementHistoryEntry(
      occurredAt: DateTime.parse(row['occurred_at'] as String).toLocal(),
      settlementId: row['id'] as String,
      amountPaise: (row['amount'] as num).toInt(),
      selfPaid: fromId == selfId,
      note: row['note'] as String?,
    );
  }
}
