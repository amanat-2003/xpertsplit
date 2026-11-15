/// Name rules for people. The database only requires a non-empty name and
/// uniqueness per owner (case-insensitive); the rest is enforced here.
class PersonName {
  const PersonName._();

  static const int maxLength = 40;

  /// Trims and collapses repeated inner spaces ("Rahul   S" -> "Rahul S").
  static String normalize(String input) =>
      input.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Case-insensitive key used to compare names, like the database index.
  static String key(String name) => name.toLowerCase();

  /// Returns an error message, or null if the (already normalized) name is fine.
  static String? validate(String name) {
    if (name.isEmpty) return 'Enter a name';
    if (name.length > maxLength) return 'Max $maxLength characters';
    return null;
  }

  static String duplicateMessage(String name) =>
      'You already have someone named $name. '
      'Use a different name, e.g. add a surname or initial';
}
