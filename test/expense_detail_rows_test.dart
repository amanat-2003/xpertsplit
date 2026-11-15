import 'package:flutter_test/flutter_test.dart';
import 'package:xpertsplit/features/expense_detail/utils/expense_detail_rows.dart';
import 'package:xpertsplit/features/expenses/models/expense.dart';

Expense _expense(List<(String, int, int)> splits) => Expense(
  id: 'e1',
  reason: 'Dinner',
  totalPaise: splits.fold(0, (sum, s) => sum + s.$2),
  occurredAt: DateTime(2026, 11, 1),
  createdAt: DateTime(2026, 11, 1),
  link: null,
  splits: [
    for (final s in splits)
      ExpenseSplit(personId: s.$1, paid: s.$2, owed: s.$3),
  ],
);

String _name(String id) =>
    const {'me': 'Amanat', 'a': 'Rahul', 'b': 'priya', 'c': 'Zoya'}[id]!;

List<String> _order(Expense e) => [
  for (final r in buildDetailRows(e, meId: 'me', nameOf: _name)) r.personId,
];

DetailRow _row(String id, String name, int paid, int owed, {bool me = false}) =>
    DetailRow(personId: id, name: name, isMe: me, paid: paid, owed: owed);

void main() {
  group('buildDetailRows ordering', () {
    test('you first, then payers by paid desc, then the rest A-Z', () {
      final e = _expense([
        ('c', 0, 100),
        ('a', 300, 100),
        ('me', 0, 100),
        ('b', 700, 100),
      ]);
      expect(_order(e), ['me', 'b', 'a', 'c']);
    });

    test('you stay first even when you are a payer', () {
      final e = _expense([('a', 900, 300), ('me', 100, 300), ('b', 0, 300)]);
      expect(_order(e), ['me', 'a', 'b']);
    });

    test('equal payers and non-payers sort A-Z, case-insensitive', () {
      final e = _expense([
        ('c', 500, 0),
        ('b', 500, 0),
        ('a', 0, 500),
        ('me', 500, 500),
      ]);
      // payers b (priya) and c (Zoya) tie on paid -> priya before Zoya.
      expect(_order(e), ['me', 'b', 'c', 'a']);
    });

    test('you not involved: just friends, payers first', () {
      final e = _expense([('a', 0, 100), ('b', 200, 100)]);
      expect(_order(e), ['b', 'a']);
    });
  });

  group('DetailRow', () {
    test('your row is named You', () {
      final rows = buildDetailRows(
        _expense([('me', 100, 50), ('a', 0, 50)]),
        meId: 'me',
        nameOf: _name,
      );
      expect(rows.first.name, 'You');
      expect(rows.first.isMe, isTrue);
      expect(rows.last.name, 'Rahul');
    });

    test('net kind: gets back, owes, settled', () {
      final back = _row('a', 'Rahul', 500, 100);
      final owes = _row('b', 'priya', 0, 100);
      final settled = _row('c', 'Zoya', 100, 100);
      expect(back.kind, NetKind.getsBack);
      expect(back.net, 400);
      expect(owes.kind, NetKind.owes);
      expect(owes.net, -100);
      expect(settled.kind, NetKind.settled);
      expect(settled.netWord, 'settled');
    });

    test('verbs agree with You vs a name', () {
      expect(_row('me', 'You', 0, 100, me: true).netWord, 'owe');
      expect(_row('a', 'Rahul', 0, 100).netWord, 'owes');
    });

    test('screen-reader label spells out paid, owes and net', () {
      expect(
        _row('a', 'Rahul', 50000, 10000).semanticLabel,
        'Rahul paid 500 rupees, owes 100 rupees, gets back 400 rupees',
      );
    });
  });
}
