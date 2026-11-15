/// A saved settlement (a `settlements` row): [fromPersonId] paid
/// [toPersonId] [amountPaise] outside the app.
class Settlement {
  const Settlement({
    required this.id,
    required this.fromPersonId,
    required this.toPersonId,
    required this.amountPaise,
    required this.occurredAt,
    required this.createdAt,
    required this.note,
  });

  final String id;
  final String fromPersonId;
  final String toPersonId;

  /// Always positive, in paise.
  final int amountPaise;
  final DateTime occurredAt;
  final DateTime createdAt;
  final String? note;

  factory Settlement.fromMap(Map<String, dynamic> map) => Settlement(
    id: map['id'] as String,
    fromPersonId: map['from_person_id'] as String,
    toPersonId: map['to_person_id'] as String,
    amountPaise: (map['amount'] as num).toInt(),
    occurredAt: DateTime.parse(map['occurred_at'] as String).toLocal(),
    createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    note: map['note'] as String?,
  );
}
