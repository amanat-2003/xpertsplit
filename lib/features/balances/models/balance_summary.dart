import 'balance_pair.dart';

/// What one friend owes you, or what you owe them. [amount] is positive paise.
class FriendBalance {
  const FriendBalance({
    required this.personId,
    required this.name,
    required this.amount,
  });

  final String personId;
  final String name;
  final int amount;
}

/// Home's numbers, derived from the pair rows. Pure Dart so it can be unit
/// tested: this is money, and a net of 0 must not hide debts in both directions.
class BalanceSummary {
  const BalanceSummary({required this.owedToYou, required this.youOwe});

  static const BalanceSummary empty = BalanceSummary(owedToYou: [], youOwe: []);

  /// Friends who owe you, largest first.
  final List<FriendBalance> owedToYou;

  /// Friends you owe, largest first.
  final List<FriendBalance> youOwe;

  int get totalOwed => owedToYou.fold(0, (sum, f) => sum + f.amount);
  int get totalOwe => youOwe.fold(0, (sum, f) => sum + f.amount);

  /// Positive = you are owed overall, negative = you owe overall.
  int get net => totalOwed - totalOwe;

  /// True when nobody owes anything either way.
  bool get isEmpty => owedToYou.isEmpty && youOwe.isEmpty;

  /// Keeps only pairs that involve [selfId]; pairs between two friends are
  /// not yours and are dropped.
  factory BalanceSummary.fromRows(List<BalancePair> rows, String selfId) {
    final owed = <FriendBalance>[];
    final owe = <FriendBalance>[];
    for (final row in rows) {
      if (row.amount <= 0) continue;
      if (row.creditorId == selfId && row.debtorId != selfId) {
        owed.add(
          FriendBalance(
            personId: row.debtorId,
            name: row.debtorName,
            amount: row.amount,
          ),
        );
      } else if (row.debtorId == selfId && row.creditorId != selfId) {
        owe.add(
          FriendBalance(
            personId: row.creditorId,
            name: row.creditorName,
            amount: row.amount,
          ),
        );
      }
    }
    int largestFirst(FriendBalance a, FriendBalance b) {
      final byAmount = b.amount.compareTo(a.amount);
      return byAmount != 0
          ? byAmount
          : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    }

    return BalanceSummary(
      owedToYou: owed..sort(largestFirst),
      youOwe: owe..sort(largestFirst),
    );
  }
}
