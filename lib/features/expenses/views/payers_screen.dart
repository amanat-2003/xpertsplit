import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_messenger.dart';
import '../../../core/utils/money.dart';
import '../../people/models/person.dart';
import '../utils/split_calculator.dart';
import 'widgets/amount_person_list.dart';
import 'widgets/discard_dialog.dart';
import 'widgets/split_bottom_bar.dart';

/// "Multiple people paid": an amount per person that must add up to the total.
/// Pops with the amounts (paise per person id) on ✓, or null when discarded.
class PayersScreen extends StatefulWidget {
  const PayersScreen({
    super.key,
    required this.people,
    required this.totalPaise,
    required this.initial,
  });

  final List<Person> people;
  final int totalPaise;
  final Map<String, int> initial;

  @override
  State<PayersScreen> createState() => _PayersScreenState();
}

class _PayersScreenState extends State<PayersScreen> {
  late final Map<String, int> _paid = {
    for (final p in widget.people) p.id: widget.initial[p.id] ?? 0,
  };
  bool _dirty = false;

  int get _sum => _paid.values.fold(0, (a, b) => a + b);

  void _apply() {
    HapticFeedback.lightImpact();
    appLogger.logBlue('PayersScreen: ✓ pressed paid=$_paid');
    final error = SplitCalculator.validatePaid(widget.totalPaise, _paid);
    if (error != null) {
      AppMessenger.showError(error);
      return;
    }
    Navigator.pop(context, Map<String, int>.of(_paid));
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.totalPaise - _sum;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        appLogger.logBlue('PayersScreen: back with changes');
        if (await confirmDiscard(context) && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Who paid?'),
          actions: [
            IconButton(
              tooltip: 'Done',
              onPressed: _apply,
              icon: const Icon(LucideIcons.check),
            ),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Text(
                'Enter how much each person paid.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: AmountPersonList(
                people: widget.people,
                values: _paid,
                onChanged: (id, paise) => setState(() {
                  _paid[id] = paise;
                  _dirty = true;
                  appLogger.logBlue('PayersScreen: $id paid $paise paise');
                }),
              ),
            ),
            SplitBottomBar(
              child: AmountProgress(
                headline:
                    '${Money.format(_sum)} of ${Money.format(widget.totalPaise)}',
                status: left == 0
                    ? 'All assigned'
                    : (left > 0
                          ? '${Money.format(left)} left'
                          : '${Money.format(-left)} over'),
                isOk: left == 0,
                isOver: left < 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
