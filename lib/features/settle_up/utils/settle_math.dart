import '../../../core/utils/money.dart';

/// Result of checking the amount text: either [paise] or an [error].
typedef SettleAmountCheck = ({int? paise, String? error});

/// Validates the typed amount against [maxPaise] (the net owed). The cap
/// exists because the direction is fixed: paying more than is owed would make
/// the payer the receiver, so the settlement would point the wrong way.
SettleAmountCheck checkSettleAmount(String text, int maxPaise) {
  if (text.trim().isEmpty) return (paise: null, error: 'Enter an amount');
  // Null for non-numeric text, more than 2 decimals, or an absurdly large
  // value (above the form-wide limit).
  final paise = Money.parseHundredths(text);
  if (paise == null) return (paise: null, error: 'Enter a valid amount');
  if (paise == 0) {
    return (paise: null, error: 'Amount must be more than ${Money.format(0)}');
  }
  if (paise > maxPaise) {
    return (
      paise: null,
      error: "Can't be more than ${Money.format(maxPaise)} owed",
    );
  }
  return (paise: paise, error: null);
}

/// Who pays and who receives, from the sign of [net]. Getting this flipped
/// moves the balance the wrong way without crashing, so it is unit tested.
///
/// [net] > 0: the friend owes you, so the friend pays you.
/// [net] < 0: you owe the friend, so you pay the friend.
({String fromId, String toId}) settlementParties({
  required String selfId,
  required String friendId,
  required int net,
}) {
  assert(net != 0, 'Settle up is never opened with nothing owed');
  return net > 0
      ? (fromId: friendId, toId: selfId)
      : (fromId: selfId, toId: friendId);
}
