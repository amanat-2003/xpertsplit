/// A friend (or "Me") as the UI sees it. Friends are just names, not accounts.
class Person {
  const Person({required this.id, required this.name, required this.isSelf});

  final String id;
  final String name;
  final bool isSelf;

  factory Person.fromMap(Map<String, dynamic> map) => Person(
    id: map['id'] as String,
    name: map['name'] as String,
    isSelf: map['is_self'] as bool,
  );

  Person copyWith({String? name}) =>
      Person(id: id, name: name ?? this.name, isSelf: isSelf);
}
