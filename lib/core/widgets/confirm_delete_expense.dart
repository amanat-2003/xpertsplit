import 'package:flutter/material.dart';

import '../utils/money.dart';

/// "Delete this expense?" confirmation, shared by the expense form and the
/// expense detail screen. Returns true when the user confirms.
Future<bool> confirmDeleteExpense(
  BuildContext context, {
  required String reason,
  required int totalPaise,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Delete this expense?'),
      content: Text(
        '"$reason" (${Money.format(totalPaise)}) '
        "will be removed. This can't be undone.",
      ),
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
  return confirmed == true;
}
