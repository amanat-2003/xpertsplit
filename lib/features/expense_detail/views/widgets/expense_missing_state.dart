import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Shown for a moment when the expense was deleted elsewhere, just before
/// the screen closes itself.
class ExpenseMissingState extends StatelessWidget {
  const ExpenseMissingState({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.receipt,
              size: 44,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'This expense no longer exists',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}
