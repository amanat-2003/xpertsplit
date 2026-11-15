import '../../../core/utils/money.dart';
import '../../expenses/models/expense.dart';

enum NetKind { getsBack, owes, settled }

/// One person's line on the detail screen (all amounts in paise).
class DetailRow {
  const DetailRow({
    required this.personId,
    required this.name,
    required this.isMe,
    required this.paid,
    required this.owed,
  });

  final String personId;

  /// "You" for your own row.
  final String name;
  final bool isMe;
  final int paid;
  final int owed;

  int get net => paid - owed;

  NetKind get kind => net > 0
      ? NetKind.getsBack
      : net < 0
      ? NetKind.owes
      : NetKind.settled;

  /// Verb for the net, agreeing with "You" vs a name.
  String get netWord => switch (kind) {
    NetKind.getsBack => isMe ? 'get back' : 'gets back',
    NetKind.owes => isMe ? 'owe' : 'owes',
    NetKind.settled => 'settled',
  };

  /// Full sentence for screen readers, so meaning never relies on colour.
  String get semanticLabel {
    final who = isMe ? 'You' : name;
    final owesVerb = isMe ? 'owe' : 'owes';
    final tail = switch (kind) {
      NetKind.getsBack => '$netWord ${_rupees(net)}',
      NetKind.owes => 'net $owesVerb ${_rupees(-net)}',
      NetKind.settled => 'settled',
    };
    return '$who paid ${_rupees(paid)}, $owesVerb ${_rupees(owed)}, $tail';
  }
}

String _rupees(int paise) {
  final text = Money.plain(paise);
  return '${text.endsWith('.00') ? text.substring(0, text.length - 3) : text} '
      'rupees';
}

/// Rows for everyone who has a split: you first, then payers (largest paid
/// first), then everyone else, A-Z within each group.
List<DetailRow> buildDetailRows(
  Expense expense, {
  required String meId,
  required String Function(String personId) nameOf,
}) {
  final rows = [
    for (final s in expense.splits)
      DetailRow(
        personId: s.personId,
        name: s.personId == meId ? 'You' : nameOf(s.personId),
        isMe: s.personId == meId,
        paid: s.paid,
        owed: s.owed,
      ),
  ];

  int group(DetailRow r) => r.isMe ? 0 : (r.paid > 0 ? 1 : 2);

  rows.sort((a, b) {
    final byGroup = group(a).compareTo(group(b));
    if (byGroup != 0) return byGroup;
    if (group(a) == 1) {
      final byPaid = b.paid.compareTo(a.paid);
      if (byPaid != 0) return byPaid;
    }
    final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    if (byName != 0) return byName;
    return a.personId.compareTo(b.personId);
  });
  return rows;
}
