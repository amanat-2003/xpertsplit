import '../../../core/utils/money.dart';

/// Pre-filled text for the OS share sheet. There's no phone number or email
/// stored for a person (they're just a name, not an account -- see
/// docs/supabase_setup.sql), so we can't send anything ourselves; the user
/// picks WhatsApp/SMS/email themselves and we hand them the wording.
/// [net] follows PersonDetailProvider's sign: positive = friend owes you.
String remindMessage({required String friendName, required int net}) {
  if (net > 0) {
    return 'Hey $friendName, you owe me ${Money.format(net)} on XpertSplit. '
        'Settle up when you can!';
  }
  return 'Hey $friendName, I owe you ${Money.format(-net)} on XpertSplit. '
      "I'll settle up soon!";
}
