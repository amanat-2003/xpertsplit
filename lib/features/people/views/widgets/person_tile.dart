import 'package:flutter/material.dart';

import '../../models/person.dart';

/// One row: initial avatar + name. "Me" gets a "You" badge and is not tappable.
class PersonTile extends StatelessWidget {
  const PersonTile({super.key, required this.person, this.onTap});

  final Person person;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial = person.name.characters.first.toUpperCase();

    return ListTile(
      onTap: person.isSelf ? null : onTap,
      leading: CircleAvatar(
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        child: Text(initial),
      ),
      title: Text(
        person.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      trailing: person.isSelf
          ? Chip(
              label: const Text('You'),
              visualDensity: VisualDensity.compact,
              backgroundColor: scheme.secondaryContainer,
              side: BorderSide.none,
            )
          : null,
    );
  }
}
