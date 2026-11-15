import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/widgets/loading_button.dart';
import '../../models/person.dart';
import '../../providers/people_provider.dart';
import '../../utils/person_name.dart';

/// Bottom sheet to add a person (person == null) or rename/delete one.
Future<void> showPersonSheet(BuildContext context, {Person? person}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => PersonSheet(person: person),
  );
}

/// Confirm dialog + delete, shared by the People row's menu, this sheet, and
/// Person detail's app bar menu. Returns true if the person was deleted (a
/// person with history is rejected by the DB; PeopleProvider shows the
/// friendly Snackbar for that).
Future<bool> confirmAndDeletePerson(BuildContext context, Person person) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('Delete ${person.name}?'),
      content: const Text('This cannot be undone.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(dialogContext).colorScheme.error,
          ),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;

  final people = context.read<PeopleProvider>();
  final ok = await people.delete(person);
  if (ok) HapticFeedback.mediumImpact();
  return ok;
}

class PersonSheet extends StatefulWidget {
  const PersonSheet({super.key, this.person});

  final Person? person;

  @override
  State<PersonSheet> createState() => _PersonSheetState();
}

class _PersonSheetState extends State<PersonSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.person?.name,
  );
  String? _error;

  bool get _isEdit => widget.person != null;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final people = context.read<PeopleProvider>();
    final name = PersonName.normalize(_controller.text);

    final error =
        PersonName.validate(name) ??
        (people.isNameTaken(name, exceptId: widget.person?.id)
            ? PersonName.duplicateMessage(name)
            : null);
    if (error != null) {
      setState(() => _error = error);
      return;
    }

    // Renaming to the exact same name: nothing to save.
    if (_isEdit && name == widget.person!.name) {
      Navigator.pop(context);
      return;
    }

    final ok = _isEdit
        ? await people.rename(widget.person!, name)
        : await people.add(name);
    if (ok) HapticFeedback.lightImpact();
    if (ok && mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirmAndDeletePerson(context, widget.person!);
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      // Lifts the sheet above the keyboard.
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Selector<PeopleProvider, bool>(
            selector: (_, people) => people.isSaving,
            builder: (context, isSaving, _) => Row(
              children: [
                Expanded(
                  child: Text(
                    _isEdit ? 'Edit person' : 'Add person',
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                // Delete lives up here, away from Save, so it is hard to mis-tap.
                if (_isEdit)
                  IconButton(
                    tooltip: 'Delete ${widget.person!.name}',
                    onPressed: isSaving ? null : _delete,
                    icon: const Icon(LucideIcons.trash2, size: 20),
                    color: scheme.error,
                    style: IconButton.styleFrom(
                      backgroundColor: scheme.errorContainer.withValues(
                        alpha: 0.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            maxLength: PersonName.maxLength,
            decoration: InputDecoration(labelText: 'Name', errorText: _error),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 8),
          Selector<PeopleProvider, bool>(
            selector: (_, people) => people.isSaving,
            builder: (context, isSaving, _) => LoadingButton(
              label: 'Save',
              onPressed: _save,
              isLoading: isSaving,
            ),
          ),
        ],
      ),
    );
  }
}
