import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/tap_scale.dart';
import '../../models/balance_summary.dart';

/// "Settled up (N)": a header that opens and closes the list of friends whose
/// balance is 0. The count stays visible while closed.
class SettledSection extends StatelessWidget {
  const SettledSection({
    super.key,
    required this.friends,
    required this.expanded,
    required this.onToggle,
    required this.onTapFriend,
  });

  final List<FriendBalance> friends;
  final bool expanded;
  final VoidCallback onToggle;
  final void Function(FriendBalance) onTapFriend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: expanded,
          label: 'Settled up, ${friends.length} friends',
          child: ExcludeSemantics(
            child: InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Settled up (${friends.length})',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      expanded ? 'Hide' : 'Show',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      expanded ? LucideIcons.eyeOff : LucideIcons.eye,
                      size: 18,
                      color: scheme.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: expanded
              ? Card(
                  margin: const EdgeInsets.only(top: 4),
                  child: Column(
                    children: [
                      for (var i = 0; i < friends.length; i++) ...[
                        if (i > 0) const Divider(indent: 76),
                        _SettledRow(
                          key: ValueKey(friends[i].personId),
                          friend: friends[i],
                          onTap: () => onTapFriend(friends[i]),
                        ),
                      ],
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _SettledRow extends StatelessWidget {
  const _SettledRow({super.key, required this.friend, required this.onTap});

  final FriendBalance friend;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;

    return Semantics(
      container: true,
      label: '${friend.name} is settled up',
      child: ExcludeSemantics(
        child: TapScale(
          pressedScale: 0.98,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    PersonAvatar(
                      name: friend.name,
                      colorKey: friend.personId,
                      radius: 22,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            friend.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            'Settled up',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(LucideIcons.checkCircle2, color: colors.owed),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
