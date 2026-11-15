import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

class PersonDetailLoadError extends StatelessWidget {
  const PersonDetailLoadError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(
            LucideIcons.cloudOff,
            size: 44,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text("Couldn't load this person", style: theme.textTheme.titleMedium),
          const SizedBox(height: 16),
          SizedBox(
            width: 160,
            child: FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ),
        ],
      ),
    );
  }
}
