import 'package:flutter/material.dart';

import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/tap_scale.dart';
import '../../models/person.dart';
import 'person_menu_button.dart';

/// One row: avatar + name. Tap opens Person detail (rename/delete moved to
/// the trailing `⋮` menu). "Me" gets a "You" badge instead and is not
/// tappable -- there's no detail screen for yourself.
class PersonTile extends StatelessWidget {
  const PersonTile({super.key, required this.person, this.onTap});

  final Person person;

  /// Opens Person detail. Ignored for "Me".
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
          : PersonMenuButton(person: person),
    );

    // "Me" is not tappable, so it gets no press effect.
    return person.isSelf ? tile : TapScale(pressedScale: 0.98, child: tile);
  }
}
