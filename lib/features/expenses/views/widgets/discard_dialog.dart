import 'package:flutter/material.dart';

/// "Discard changes?" confirmation. Returns true when the user discards.
Future<bool> confirmDiscard(
  BuildContext context, {
  String title = 'Discard changes?',
  String message = 'Your changes will be lost.',
}) async {
  final discard = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Keep editing'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(dialogContext).colorScheme.error,
          ),
          child: const Text('Discard'),
        ),
      ],
    ),
  );
  return discard == true;
}
