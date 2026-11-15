import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Settle up (placeholder until that screen is designed) and Remind. Hidden
/// entirely when nothing is owed either way -- there's nothing to settle or
/// remind anyone about.
class PersonDetailActions extends StatelessWidget {
  const PersonDetailActions({
    super.key,
    required this.net,
    required this.onSettleUp,
    required this.onRemind,
  });

  final int net;
  final VoidCallback onSettleUp;
  final VoidCallback onRemind;

  @override
  Widget build(BuildContext context) {
    if (net == 0) return const SizedBox.shrink();
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: onSettleUp,
            icon: const Icon(LucideIcons.banknote, size: 18),
            label: const Text('Settle up'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onRemind,
            icon: const Icon(LucideIcons.share2, size: 18),
            label: const Text('Remind'),
          ),
        ),
      ],
    );
  }
}
