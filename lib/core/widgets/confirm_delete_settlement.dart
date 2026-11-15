import 'package:flutter/material.dart';

import '../utils/money.dart';

/// "Delete this settlement?" confirmation, shared by Person detail and
/// Activity. Returns true when the user confirms.
Future<bool> confirmDeleteSettlement(
  BuildContext context, {
  required int amountPaise,
  required String otherName,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Delete this settlement?'),
      content: Text(
        'The ${Money.format(amountPaise)} payment will be removed and the '
        'balance with $otherName will change back.',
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
