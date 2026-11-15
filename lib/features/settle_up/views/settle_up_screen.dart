import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_messenger.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/amount_field.dart';
import '../models/settle_request.dart';
import '../providers/settle_up_provider.dart';
import '../utils/settle_math.dart';
import 'widgets/settle_bottom_bar.dart';
import 'widgets/settle_header.dart';
import 'widgets/settle_info_banner.dart';

/// Records a payment between you and one friend. Full screen, no bottom nav
/// (same as the expense form). The direction is fixed by who owes whom and
/// the amount is capped at what is owed; see settle_math.dart. Pops with
/// `true` after a successful save so Person detail can reload.
class SettleUpScreen extends StatefulWidget {
  const SettleUpScreen({super.key, required this.request});

  final SettleRequest request;

  @override
  State<SettleUpScreen> createState() => _SettleUpScreenState();
}

class _SettleUpScreenState extends State<SettleUpScreen> {
  late final TextEditingController _amountController;
  final TextEditingController _noteController = TextEditingController();

  late DateTime _date;
  late int _cap; // the net owed, in paise
  late SettleAmountCheck _check;

  @override
  void initState() {
    super.initState();
    final request = widget.request;
    _cap = request.net.abs();
    final now = DateTime.now();
    _date = DateTime(now.year, now.month, now.day);
    // Pre-filled with everything owed; edit it down for a partial payment.
    _amountController = TextEditingController(text: Money.plain(_cap));
    _check = checkSettleAmount(_amountController.text, _cap);
    appLogger.logBlue(
      'SettleUp: opened for ${request.friendName} '
      '(net=${request.net}, cap=$_cap)',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onAmountChanged(String text) {
    setState(() => _check = checkSettleAmount(text, _cap));
    appLogger.logBlue(
      'SettleUp: amount "$text" -> '
      '${_check.paise != null ? "${_check.paise} paise" : _check.error}',
    );
  }

  Future<void> _pickDate() async {
    HapticFeedback.selectionClick();
    appLogger.logBlue('SettleUp: date button pressed');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      // A payment that already happened can't be in the future.
      lastDate: today,
    );
    if (picked == null) {
      appLogger.logBlue('SettleUp: date picker dismissed');
      return;
    }
    setState(() => _date = DateTime(picked.year, picked.month, picked.day));
    appLogger.logBlue('SettleUp: date = $_date');
  }

  Future<void> _save() async {
    final paise = _check.paise;
    if (paise == null) return; // Save is disabled, this is only a guard
    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();

    final request = widget.request;
    final parties = settlementParties(
      selfId: request.selfId,
      friendId: request.friendId,
      net: request.net,
    );
    // Today saves with the current time; a past day keeps the current
    // time-of-day, so same-day ordering stays sensible.
    final now = DateTime.now();
    final occurredAt = DateTime(
      _date.year,
      _date.month,
      _date.day,
      now.hour,
      now.minute,
      now.second,
    );
    final note = _noteController.text.trim();

    appLogger.logBlue(
      'SettleUp: Save pressed (${request.friendName}, $paise paise, '
      'from=${parties.fromId}, to=${parties.toId}, at=$occurredAt, '
      'note=${note.isEmpty ? "none" : "yes"})',
    );
    final provider = context.read<SettleUpProvider>();
    final ok = await provider.add(
      fromPersonId: parties.fromId,
      toPersonId: parties.toId,
      amountPaise: paise,
      occurredAt: occurredAt,
      note: note.isEmpty ? null : note,
    );
    if (!ok || !mounted) return;
    HapticFeedback.mediumImpact();
    AppMessenger.showInfo('Payment recorded');
    appLogger.logGreen('SettleUp: done, closing');
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final request = widget.request;
    // Only complain once the user has typed something; the pre-filled value
    // is always valid and an emptied field just disables Save.
    final showError = _amountController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Record a payment')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SettleHeader(request: request),
                  const SizedBox(height: 28),
                  AmountField(
                    controller: _amountController,
                    errorText: showError ? _check.error : null,
                    onChanged: _onAmountChanged,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Up to ${Money.format(_cap)} owed',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _noteController,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    maxLength: 100,
                    buildCounter:
                        (
                          _, {
                          required currentLength,
                          required isFocused,
                          maxLength,
                        }) => null,
                    decoration: const InputDecoration(
                      hintText: 'Add a note (optional)',
                      prefixIcon: Icon(LucideIcons.pencil),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const SettleInfoBanner(),
                ],
              ),
            ),
          ),
          Consumer<SettleUpProvider>(
            builder: (context, provider, _) => SettleBottomBar(
              date: _date,
              canSave: _check.paise != null,
              isSaving: provider.isSaving,
              onPickDate: _pickDate,
              onSave: _save,
            ),
          ),
        ],
      ),
    );
  }
}
