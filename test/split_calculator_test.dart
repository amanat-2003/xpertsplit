import 'package:flutter_test/flutter_test.dart';
import 'package:xpertsplit/core/utils/money.dart';
import 'package:xpertsplit/features/expenses/models/expense.dart';
import 'package:xpertsplit/features/expenses/models/split_config.dart';
import 'package:xpertsplit/features/expenses/utils/split_calculator.dart';

int sum(Iterable<int> values) => values.fold(0, (a, b) => a + b);

SplitConfig configFor(List<String> ids, SplitType type) {
  final c = SplitConfig(type: type);
  for (final id in ids) {
    c.addPerson(id);
  }
  return c;
}

void main() {
  group('Money.parseHundredths', () {
    test('whole, one and two decimals', () {
      expect(Money.parseHundredths('223'), 22300);
      expect(Money.parseHundredths('223.5'), 22350);
      expect(Money.parseHundredths('223.56'), 22356);
    });
    test('leading and trailing dot', () {
      expect(Money.parseHundredths('.5'), 50);
      expect(Money.parseHundredths('223.'), 22300);
    });
    test('rejects bad input', () {
      expect(Money.parseHundredths(''), isNull);
      expect(Money.parseHundredths('.'), isNull);
      expect(Money.parseHundredths('223.567'), isNull);
      expect(Money.parseHundredths('abc'), isNull);
      expect(Money.parseHundredths('-5'), isNull);
    });
    test('respects the cap', () {
      expect(Money.parseHundredths('9999999.99'), 999999999);
      expect(Money.parseHundredths('10000000'), isNull);
    });
  });

  group('Money formatting', () {
    test('plain', () => expect(Money.plain(22356), '223.56'));
    test('plain pads paise', () => expect(Money.plain(5), '0.05'));
    test('Indian grouping', () {
      expect(Money.format(22356), '₹223.56');
      expect(Money.format(123456789), '₹12,34,567.89');
      expect(Money.format(100000), '₹1,000.00');
    });
  });

  group('largestRemainder', () {
    test('Rs 100 among 3 -> 3334 + 3333 + 3333', () {
      expect(SplitCalculator.largestRemainder(10000, [1, 1, 1]), [
        3334,
        3333,
        3333,
      ]);
    });
    test('1:2 shares of 1000 paise -> 333 and 667 (bigger loser gets it)', () {
      expect(SplitCalculator.largestRemainder(1000, [1, 2]), [333, 667]);
    });
    test('Rs 223.56 among 4 -> 5589 each', () {
      expect(SplitCalculator.largestRemainder(22356, [1, 1, 1, 1]), [
        5589,
        5589,
        5589,
        5589,
      ]);
    });
    test('zero weight person gets nothing and sum is exact', () {
      final r = SplitCalculator.largestRemainder(10001, [1, 0, 1]);
      expect(r[1], 0);
      expect(sum(r), 10001);
    });
    test('always sums to the total', () {
      for (final total in [1, 7, 99, 10000, 22356, 999999999]) {
        for (final weights in [
          [1, 1, 1],
          [3, 5, 7],
          [1, 2, 3, 4, 5],
          [2500, 2500, 5000],
        ]) {
          expect(sum(SplitCalculator.largestRemainder(total, weights)), total);
        }
      }
    });
    test('throws when weights are all zero', () {
      expect(
        () => SplitCalculator.largestRemainder(100, [0, 0]),
        throwsArgumentError,
      );
    });
  });

  group('computeOwed', () {
    final ids = ['a', 'b', 'c'];

    test('equally among selected only', () {
      final c = configFor(ids, SplitType.equally)..selected.remove('c');
      final r = SplitCalculator.computeOwed(
        total: 10001,
        config: c,
        participantIds: ids,
      );
      expect(r.owed, {'a': 5001, 'b': 5000});
    });
    test('equally with nobody selected is an error', () {
      final c = configFor(ids, SplitType.equally)..selected.clear();
      final r = SplitCalculator.computeOwed(
        total: 100,
        config: c,
        participantIds: ids,
      );
      expect(r.error, isNotNull);
    });
    test('unequally must add up to the total', () {
      final c = configFor(ids, SplitType.unequally)
        ..exact['a'] = 12000
        ..exact['b'] = 8000;
      final ok = SplitCalculator.computeOwed(
        total: 20000,
        config: c,
        participantIds: ids,
      );
      expect(ok.owed, {'a': 12000, 'b': 8000, 'c': 0});
      final bad = SplitCalculator.computeOwed(
        total: 25000,
        config: c,
        participantIds: ids,
      );
      expect(bad.error, contains('left'));
      final over = SplitCalculator.computeOwed(
        total: 15000,
        config: c,
        participantIds: ids,
      );
      expect(over.error, contains('over'));
    });
    test('percentages must add up to 100', () {
      final c = configFor(ids, SplitType.percentages)
        ..percent['a'] = 5000
        ..percent['b'] = 3000;
      expect(
        SplitCalculator.computeOwed(
          total: 10000,
          config: c,
          participantIds: ids,
        ).error,
        isNotNull,
      );
      c.percent['c'] = 2000;
      final r = SplitCalculator.computeOwed(
        total: 10000,
        config: c,
        participantIds: ids,
      );
      expect(r.owed, {'a': 5000, 'b': 3000, 'c': 2000});
    });
    test('shares split in proportion', () {
      final c = configFor(ids, SplitType.shares)
        ..shares['a'] = 1
        ..shares['b'] = 2
        ..shares['c'] = 0;
      final r = SplitCalculator.computeOwed(
        total: 1000,
        config: c,
        participantIds: ids,
      );
      expect(r.owed, {'a': 333, 'b': 667, 'c': 0});
    });
    test('all-zero shares is an error', () {
      final c = configFor(ids, SplitType.shares)
        ..shares.updateAll((_, _) => 0);
      expect(
        SplitCalculator.computeOwed(
          total: 100,
          config: c,
          participantIds: ids,
        ).error,
        isNotNull,
      );
    });
  });

  group('validatePaid and buildSplits', () {
    test('paid must equal the total', () {
      expect(
        SplitCalculator.validatePaid(10000, {'a': 6000, 'b': 4000}),
        isNull,
      );
      expect(
        SplitCalculator.validatePaid(10000, {'a': 6000}),
        contains('left'),
      );
      expect(
        SplitCalculator.validatePaid(10000, {'a': 11000}),
        contains('over'),
      );
    });
    test('uninvolved people get no row, rows follow chip order', () {
      final splits = SplitCalculator.buildSplits(
        participantIds: ['me', 'a', 'b'],
        paid: {'a': 10000},
        owed: {'a': 5000, 'b': 5000},
      );
      expect(splits.map((s) => s.personId), ['a', 'b']);
      expect(sum(splits.map((s) => s.paid)), 10000);
      expect(sum(splits.map((s) => s.owed)), 10000);
    });
  });

  group(
    'worked example from PROJECT_CONTEXT (T1 dinner, A paid 300 for A,B,C)',
    () {
      test('everyone owes 100', () {
        final ids = ['A', 'B', 'C'];
        final c = configFor(ids, SplitType.equally);
        final owed = SplitCalculator.computeOwed(
          total: 30000,
          config: c,
          participantIds: ids,
        ).owed!;
        expect(owed, {'A': 10000, 'B': 10000, 'C': 10000});
      });
    },
  );

  group('inferConfig', () {
    Expense expense(List<ExpenseSplit> splits, int total) => Expense(
      id: 'x',
      reason: 'r',
      totalPaise: total,
      occurredAt: DateTime(2026),
      createdAt: DateTime(2026),
      link: null,
      splits: splits,
    );
    test('near-equal owed amounts reopen as equally', () {
      final e = expense([
        const ExpenseSplit(personId: 'a', paid: 10000, owed: 3334),
        const ExpenseSplit(personId: 'b', paid: 0, owed: 3333),
        const ExpenseSplit(personId: 'c', paid: 0, owed: 3333),
      ], 10000);
      final c = SplitCalculator.inferConfig(e, ['a', 'b', 'c', 'd']);
      expect(c.type, SplitType.equally);
      expect(c.selected, {'a', 'b', 'c'});
    });
    test('uneven owed amounts reopen as unequally', () {
      final e = expense([
        const ExpenseSplit(personId: 'a', paid: 10000, owed: 7000),
        const ExpenseSplit(personId: 'b', paid: 0, owed: 3000),
      ], 10000);
      final c = SplitCalculator.inferConfig(e, ['a', 'b']);
      expect(c.type, SplitType.unequally);
      expect(c.exact, {'a': 7000, 'b': 3000});
    });
  });
}
