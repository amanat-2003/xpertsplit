import 'package:flutter_test/flutter_test.dart';
import 'package:xpertsplit/features/settle_up/utils/settle_math.dart';

void main() {
  group('checkSettleAmount (cap = Rs 499.40 = 49940 paise)', () {
    const cap = 49940;

    test('empty, whitespace, non-numeric and zero are invalid', () {
      expect(checkSettleAmount('', cap).paise, isNull);
      expect(checkSettleAmount('   ', cap).error, 'Enter an amount');
      expect(checkSettleAmount('abc', cap).error, 'Enter a valid amount');
      expect(checkSettleAmount('.', cap).error, 'Enter a valid amount');
      expect(checkSettleAmount('0', cap).paise, isNull);
      expect(checkSettleAmount('0.00', cap).error, isNotNull);
    });

    test('more than 2 decimals is invalid', () {
      expect(checkSettleAmount('10.123', cap).error, 'Enter a valid amount');
    });

    test('smallest amount, decimals and whole rupees parse to paise', () {
      expect(checkSettleAmount('0.01', cap), (paise: 1, error: null));
      expect(checkSettleAmount('.5', cap), (paise: 50, error: null));
      expect(checkSettleAmount('223.5', cap), (paise: 22350, error: null));
      expect(checkSettleAmount('100', cap), (paise: 10000, error: null));
    });

    test('exactly the net owed is valid', () {
      expect(checkSettleAmount('499.40', cap), (paise: 49940, error: null));
    });

    test('one paisa over the net owed is invalid', () {
      final result = checkSettleAmount('499.41', cap);
      expect(result.paise, isNull);
      expect(result.error, contains('more than'));
      expect(result.error, contains('499.40'));
    });
  });

  group('settlementParties', () {
    test('friend owes you (net > 0): friend pays you', () {
      final p = settlementParties(selfId: 'me', friendId: 'f', net: 100);
      expect(p.fromId, 'f');
      expect(p.toId, 'me');
    });

    test('you owe the friend (net < 0): you pay the friend', () {
      final p = settlementParties(selfId: 'me', friendId: 'f', net: -100);
      expect(p.fromId, 'me');
      expect(p.toId, 'f');
    });
  });
}
