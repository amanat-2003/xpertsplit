import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/utils/app_logger.dart';
import '../../models/person.dart';
import 'person_sheet.dart';

/// The `⋮` Rename/Delete menu, shared by People rows and Person detail's app
/// bar. Never shown for "Me" (see callers).
class PersonMenuButton extends StatelessWidget {
  const PersonMenuButton({super.key, required this.person, this.onDeleted});

  final Person person;

  /// Called after a successful delete, e.g. so Person detail can navigate
  /// back (the person it was showing no longer exists).
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_PersonMenuAction>(
      tooltip: 'More options for ${person.name}',
      icon: const Icon(LucideIcons.moreVertical, size: 20),
      onSelected: (action) async {
        appLogger.logBlue('PersonMenuButton: $action tapped (${person.name})');
        switch (action) {
          case _PersonMenuAction.rename:
            await showPersonSheet(context, person: person);
          case _PersonMenuAction.delete:
            final ok = await confirmAndDeletePerson(context, person);
            if (ok) onDeleted?.call();
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: _PersonMenuAction.rename,
          child: ListTile(
            leading: Icon(LucideIcons.pencil, size: 18),
            title: Text('Rename'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: _PersonMenuAction.delete,
          child: ListTile(
            leading: Icon(LucideIcons.trash2, size: 18),
            title: Text('Delete'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }
}

enum _PersonMenuAction { rename, delete }
