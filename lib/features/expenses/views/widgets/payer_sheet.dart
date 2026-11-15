import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/widgets/person_avatar.dart';
import '../../providers/expense_form_provider.dart';

/// What the payer sheet returns: one person's id, or [multiple].
class PayerChoice {
  const PayerChoice.single(String this.personId) : isMultiple = false;
  const PayerChoice.multiple() : personId = null, isMultiple = true;

  final String? personId;
  final bool isMultiple;
}

/// Bottom sheet: pick the one person who paid, or "Multiple people".
Future<PayerChoice?> showPayerSheet(
  BuildContext context,
  ExpenseFormProvider form,
) {
  final theme = Theme.of(context);
  return showModalBottomSheet<PayerChoice>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Who paid?', style: theme.textTheme.headlineSmall),
            ),
            for (final p in form.participants)
              ListTile(
                onTap: () =>
                    Navigator.pop(sheetContext, PayerChoice.single(p.id)),
                leading: PersonAvatar(name: p.name, colorKey: p.id),
                title: Text(p.isSelf ? '${p.name} (you)' : p.name),
                trailing: !form.payerIsMulti && form.singlePayerId == p.id
                    ? const Icon(LucideIcons.check)
                    : null,
              ),
            const Divider(),
            ListTile(
              onTap: () =>
                  Navigator.pop(sheetContext, const PayerChoice.multiple()),
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.secondaryContainer,
                foregroundColor: theme.colorScheme.onSecondaryContainer,
                child: const Icon(LucideIcons.users, size: 20),
              ),
              title: const Text('Multiple people'),
              trailing: form.payerIsMulti
                  ? const Icon(LucideIcons.check)
                  : null,
            ),
          ],
        ),
      ),
    ),
  );
}
