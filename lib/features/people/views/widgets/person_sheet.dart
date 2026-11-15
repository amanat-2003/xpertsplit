import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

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
    final person = widget.person!;
    final people = context.read<PeopleProvider>();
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final ok = await people.delete(person);
    if (ok) HapticFeedback.mediumImpact();
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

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
          Text(
            _isEdit ? 'Edit person' : 'Add person',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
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
            builder: (context, isSaving, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: isSaving ? null : _save,
                    child: isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : const Text('Save'),
                  ),
                ),
                if (_isEdit) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: isSaving ? null : _delete,
                    style: TextButton.styleFrom(foregroundColor: scheme.error),
                    child: const Text('Delete'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
