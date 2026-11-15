/// Everything the Settle up screen needs, passed through the route's `extra`
/// from Person detail (which already holds all of it), so the screen opens
/// instantly with no loading state.
class SettleRequest {
  const SettleRequest({
    required this.friendId,
    required this.friendName,
    required this.selfId,
    required this.net,
  });

  final String friendId;
  final String friendName;

  /// The resolved "Me" people.id (not the auth user id).
  final String selfId;

  /// Positive: the friend owes you. Negative: you owe the friend. Never 0 --
  /// Person detail hides the Settle up button when nothing is owed.
  final int net;
}
