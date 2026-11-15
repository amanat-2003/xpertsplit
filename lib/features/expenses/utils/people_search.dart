import '../../../core/utils/app_logger.dart';
import '../../people/models/person.dart';
import '../../people/utils/person_name.dart';

/// Name search for the "With you and:" field.
///
/// Every space-separated word of the query must appear somewhere in the name
/// (case-insensitive substring). Names that start with the first word come
/// first, then names with a word starting with it, then the rest; A-Z inside
/// each group.
class PeopleSearch {
  const PeopleSearch._();

  /// Everyone, A-Z. Shown when the field is focused but still empty.
  static List<Person> all(List<Person> candidates) {
    final sorted = [
      ...candidates,
    ]..sort((a, b) => PersonName.key(a.name).compareTo(PersonName.key(b.name)));
    appLogger.logBlue(
      'PeopleSearch: browse (empty query) -> ${sorted.length} friend(s) '
      '${sorted.map((p) => p.name).toList()}',
    );
    return sorted;
  }

  static List<Person> filter(List<Person> candidates, String query) {
    final tokens = PersonName.normalize(
      query,
    ).toLowerCase().split(' ').where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return const [];

    int rank(String lowerName) {
      if (lowerName.startsWith(tokens.first)) return 0;
      if (lowerName.split(' ').any((w) => w.startsWith(tokens.first))) return 1;
      return 2;
    }

    final matches =
        [
          for (final p in candidates)
            if (tokens.every(p.name.toLowerCase().contains)) p,
        ]..sort((a, b) {
          final byRank = rank(
            a.name.toLowerCase(),
          ).compareTo(rank(b.name.toLowerCase()));
          return byRank != 0
              ? byRank
              : PersonName.key(a.name).compareTo(PersonName.key(b.name));
        });
    appLogger.logBlue(
      'PeopleSearch: query="$query" tokens=$tokens -> '
      '${matches.length} of ${candidates.length} match '
      '${matches.map((p) => p.name).toList()}',
    );
    return matches;
  }
}
