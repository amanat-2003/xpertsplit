/// One row of `pair_balances_named`: [debtorId] owes [creditorId] [amount].
class BalancePair {
  const BalancePair({
    required this.debtorId,
    required this.debtorName,
    required this.creditorId,
    required this.creditorName,
    required this.amount,
  });

  final String debtorId;
  final String debtorName;
  final String creditorId;
  final String creditorName;

  /// Always positive, in paise.
  final int amount;

  factory BalancePair.fromMap(Map<String, dynamic> map) => BalancePair(
    debtorId: map['debtor_id'] as String,
    debtorName: map['debtor_name'] as String,
    creditorId: map['creditor_id'] as String,
    creditorName: map['creditor_name'] as String,
    amount: (map['amount'] as num).toInt(),
  );
}
