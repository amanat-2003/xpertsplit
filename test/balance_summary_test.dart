import 'package:flutter_test/flutter_test.dart';
import 'package:xpertsplit/features/balances/models/balance_pair.dart';
import 'package:xpertsplit/features/balances/models/balance_summary.dart';

BalancePair pair(String debtor, String creditor, int amount) => BalancePair(
  debtorId: debtor,
  debtorName: debtor,
  creditorId: creditor,
  creditorName: creditor,
  amount: amount,
);

void main() {
  // Worked example from the docs: Me/Rahul/Priya. Dinner 300 (Me paid),
  // Cab 200 (Rahul paid, Rahul+Priya), Movie 600 (Priya paid, all three).
  final example = [
    pair('Rahul', 'Me', 10000),
    pair('Me', 'Priya', 10000),
    pair('Rahul', 'Priya', 10000),
  ];

  test('debts in both directions: net is 0 but both sides are shown', () {
    final s = BalanceSummary.fromRows(example, 'Me');
    expect(s.totalOwed, 10000);
    expect(s.totalOwe, 10000);
    expect(s.net, 0);
    expect(s.isEmpty, isFalse);
    expect(s.owedToYou.single.name, 'Rahul');
    expect(s.youOwe.single.name, 'Priya');
  });

  test('pairs between two friends are ignored', () {
    final s = BalanceSummary.fromRows([pair('Rahul', 'Priya', 10000)], 'Me');
    expect(s.isEmpty, isTrue);
    expect(s.net, 0);
  });

  test('one-sided balance, sorted largest first', () {
    final s = BalanceSummary.fromRows([
      pair('A', 'Me', 5000),
      pair('B', 'Me', 30000),
      pair('C', 'Me', 5000),
    ], 'Me');
    expect(s.owedToYou.map((f) => f.name), ['B', 'A', 'C']);
    expect(s.youOwe, isEmpty);
    expect(s.net, 40000);
  });

  test('after Rahul pays Priya, only the Me rows remain', () {
    final s = BalanceSummary.fromRows([
      pair('Rahul', 'Me', 10000),
      pair('Me', 'Priya', 10000),
    ], 'Me');
    expect(s.net, 0);
    expect(s.owedToYou.length + s.youOwe.length, 2);
  });
}
