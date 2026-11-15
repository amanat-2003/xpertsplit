import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/widgets/person_avatar.dart';
import '../../../people/models/person.dart';

/// Matching friends for the typed text, plus an "add as new friend" row when
/// no one has exactly that name.
class ParticipantSuggestions extends StatelessWidget {
  const ParticipantSuggestions({
    super.key,
    required this.query,
    required this.results,
    required this.existingExactMatch,
    required this.exactMatchAlreadyAdded,
    required this.onPick,
    required this.onAddNew,
  });

  /// Normalized (trimmed) query text.
  final String query;
  final List<Person> results;

  /// A person (anyone, even already added) whose name equals the query.
  final Person? existingExactMatch;
  final bool exactMatchAlreadyAdded;
  final ValueChanged<Person> onPick;
  final VoidCallback onAddNew;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
    );

    // Empty query = browsing: list everyone not yet added, no "add" row.
    final browsing = query.isEmpty;

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
      children: [
        if (browsing && results.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              'No friends to add yet. Type a name to add someone new.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        if (results.isNotEmpty) label('Friends'),
        for (final p in results)
          ListTile(
            key: ValueKey(p.id),
            onTap: () => onPick(p),
            leading: PersonAvatar(name: p.name, colorKey: p.id),
            title: _Highlighted(name: p.name, query: query),
          ),
        if (!browsing && existingExactMatch == null)
          ListTile(
            onTap: onAddNew,
            leading: CircleAvatar(
              backgroundColor: scheme.secondaryContainer,
              foregroundColor: scheme.onSecondaryContainer,
              child: const Icon(LucideIcons.userPlus, size: 20),
            ),
            title: Text('Add "$query" as a new friend'),
          )
        else if (!browsing && exactMatchAlreadyAdded)
          ListTile(
            enabled: false,
            leading: const Icon(LucideIcons.check),
            title: Text(
              '${existingExactMatch!.name} is already in this expense',
            ),
          ),
      ],
    );
  }
}

/// Name with the first occurrence of each typed word in the accent colour.
class _Highlighted extends StatelessWidget {
  const _Highlighted({required this.name, required this.query});

  final String name;
  final String query;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lower = name.toLowerCase();
    final marked = List<bool>.filled(name.length, false);
    for (final token in query.toLowerCase().split(' ')) {
      if (token.isEmpty) continue;
      final at = lower.indexOf(token);
      if (at < 0) continue;
      for (var i = at; i < at + token.length; i++) {
        marked[i] = true;
      }
    }
    final spans = <TextSpan>[];
    var start = 0;
    for (var i = 1; i <= name.length; i++) {
      if (i == name.length || marked[i] != marked[start]) {
        spans.add(
          TextSpan(
            text: name.substring(start, i),
            style: marked[start]
                ? TextStyle(
                    color: theme.colorScheme.secondary,
                    fontWeight: FontWeight.w700,
                  )
                : null,
          ),
        );
        start = i;
      }
    }
    return Text.rich(
      TextSpan(style: theme.textTheme.titleMedium, children: spans),
    );
  }
}
