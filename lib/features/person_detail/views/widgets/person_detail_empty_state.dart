import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Shown when there's no shared history at all with this friend yet (a
/// brand-new friend, or one you've never split an expense or settled with).
class PersonDetailEmptyState extends StatelessWidget {
  const PersonDetailEmptyState({super.key, required this.friendName});

  final String friendName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: scheme.secondaryContainer,
            foregroundColor: scheme.onSecondaryContainer,
            child: const Icon(LucideIcons.receipt, size: 30),
          ),
          const SizedBox(height: 20),
          Text('No history yet', style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            'Nothing shared with $friendName yet.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
