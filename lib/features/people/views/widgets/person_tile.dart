import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/tap_scale.dart';
import '../../models/person.dart';

/// One row: avatar + name. "Me" gets a "You" badge and is not tappable.
class PersonTile extends StatelessWidget {
  const PersonTile({super.key, required this.person, this.onTap});

  final Person person;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final tile = ListTile(
      onTap: person.isSelf ? null : onTap,
      minTileHeight: 68,
      leading: PersonAvatar(name: person.name, colorKey: person.id),
      title: Text(person.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: person.isSelf
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'You',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onTertiaryContainer,
                ),
              ),
            )
          : Icon(LucideIcons.chevronRight, color: scheme.outline, size: 20),
    );

    // "Me" is not tappable, so it gets no press effect.
    return person.isSelf ? tile : TapScale(pressedScale: 0.98, child: tile);
  }
}
