import 'package:flutter_test/flutter_test.dart';
import 'package:xpertsplit/features/balances/models/settled_friends.dart';

void main() {
  const names = {'me': 'Me', 'a': 'Zoya', 'b': 'amit', 'c': 'Carl', 'd': 'Dan'};

  List<String> run(Interactions i, Set<String> active) => settledFriends(
    selfId: 'me',
    interactions: i,
    activeIds: active,
  ).map((f) => f.name).toList();

  test('shared expense with zero balance is settled; sorted by name', () {
    final i = Interactions(
      splits: [
        (transactionId: 't1', personId: 'me'),
        (transactionId: 't1', personId: 'a'),
        (transactionId: 't2', personId: 'me'),
        (transactionId: 't2', personId: 'b'),
      ],
      settlements: [],
      names: names,
    );
    expect(run(i, {}), ['amit', 'Zoya']);
  });

  test('friends with a balance are not settled', () {
    final i = Interactions(
      splits: [
        (transactionId: 't1', personId: 'me'),
        (transactionId: 't1', personId: 'a'),
      ],
      settlements: [],
      names: names,
    );
    expect(run(i, {'a'}), isEmpty);
  });

  test('settlement with me counts; settlement between friends does not', () {
    final i = Interactions(
      splits: [],
      settlements: [(from: 'c', to: 'me'), (from: 'a', to: 'b')],
      names: names,
    );
    expect(run(i, {}), ['Carl']);
  });

  test('expense between two friends without me is ignored', () {
    final i = Interactions(
      splits: [
        (transactionId: 't1', personId: 'a'),
        (transactionId: 't1', personId: 'b'),
      ],
      settlements: [],
      names: names,
    );
    expect(run(i, {}), isEmpty);
  });

  test('never transacted friends and self are excluded; amount is 0', () {
    final i = Interactions(
      splits: [(transactionId: 't1', personId: 'me')],
      settlements: [],
      names: names,
    );
    expect(run(i, {}), isEmpty);
    final j = Interactions(
      splits: [
        (transactionId: 't1', personId: 'me'),
        (transactionId: 't1', personId: 'd'),
      ],
      settlements: [],
      names: names,
    );
    expect(
      settledFriends(
        selfId: 'me',
        interactions: j,
        activeIds: {},
      ).single.amount,
      0,
    );
  });
}
