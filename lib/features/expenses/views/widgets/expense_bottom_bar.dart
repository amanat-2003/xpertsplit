import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/app_logger.dart';
import '../../providers/expense_form_provider.dart';
import '../../utils/date_labels.dart';
import 'link_sheet.dart';

/// Date and link buttons. Sits above the keyboard (the screen puts it at the
/// bottom of a Column that resizes with the keyboard).
class ExpenseBottomBar extends StatelessWidget {
  const ExpenseBottomBar({super.key, required this.onSave});

  /// Same action as the ✓ in the app bar, but labelled and in thumb reach.
  final VoidCallback onSave;

  Future<void> _pickDate(BuildContext context) async {
    HapticFeedback.selectionClick();
    final form = context.read<ExpenseFormProvider>();
    appLogger.logBlue('ExpenseForm: date button pressed');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final earliest = DateTime(now.year - 5, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: form.date.isAfter(today) ? today : form.date,
      firstDate: form.date.isBefore(earliest) ? form.date : earliest,
      lastDate: today,
    );
    if (picked == null) {
      appLogger.logBlue('ExpenseForm: date picker dismissed');
      return;
    }
    form.setDate(picked);
  }

  Future<void> _editLink(BuildContext context) async {
    HapticFeedback.selectionClick();
    final form = context.read<ExpenseFormProvider>();
    appLogger.logBlue('ExpenseForm: link button pressed');
    final result = await showLinkSheet(context, current: form.link);
    if (result == null) {
      appLogger.logBlue('ExpenseForm: link sheet dismissed');
      return;
    }
    form.setLink(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Consumer<ExpenseFormProvider>(
            builder: (context, form, _) => Row(
              children: [
                ActionChip(
                  avatar: const Icon(LucideIcons.calendar, size: 18),
                  label: Text(relativeDateLabel(form.date)),
                  onPressed: () => _pickDate(context),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: ActionChip(
                    avatar: Icon(
                      LucideIcons.link,
                      size: 18,
                      color: form.link == null ? null : scheme.secondary,
                    ),
                    label: Text(
                      form.link ?? 'Add link',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () => _editLink(context),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: form.isSaving ? null : onSave,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  child: form.isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(form.isEdit ? 'Save changes' : 'Save'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
