import 'balance_summary.dart';

/// Who has shared at least one expense or settlement with "Me", from raw
/// table rows. Pure Dart so it can be unit tested.
class Interactions {
  const Interactions({
    required this.splits,
    required this.settlements,
    required this.names,
  });

  /// (transactionId, personId) for every split row.
  final List<({String transactionId, String personId})> splits;

  /// (fromPersonId, toPersonId) for every settlement.
  final List<({String from, String to})> settlements;

  /// personId -> name.
  final Map<String, String> names;
}

/// Friends you have shared an expense or settlement with whose balance is now
/// exactly 0: [interactions] minus [activeIds] (friends who still owe or are
/// owed). Friends never transacted with are not included. Sorted by name.
/// [FriendBalance.amount] is 0 for every row.
List<FriendBalance> settledFriends({
  required String selfId,
  required Interactions interactions,
  required Set<String> activeIds,
}) {
  final myTransactions = {
    for (final s in interactions.splits)
      if (s.personId == selfId) s.transactionId,
  };
  final met = <String>{
    for (final s in interactions.splits)
      if (myTransactions.contains(s.transactionId)) s.personId,
    for (final s in interactions.settlements)
      if (s.from == selfId) s.to else if (s.to == selfId) s.from,
  }..remove(selfId);

  final result = <FriendBalance>[
    for (final id in met)
      if (!activeIds.contains(id) && interactions.names[id] != null)
        FriendBalance(personId: id, name: interactions.names[id]!, amount: 0),
  ];
  result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return result;
}
