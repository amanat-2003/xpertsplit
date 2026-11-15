import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../auth/models/app_user.dart';
import '../../../auth/providers/auth_provider.dart';

/// Greeting and the entry point to Settings.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Selector<AuthProvider, AppUser?>(
      selector: (_, auth) => auth.user,
      builder: (context, user, _) {
        final name = user?.name ?? '';
        return Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back,',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Semantics(
              button: true,
              label: 'Settings',
              child: InkResponse(
                radius: 30,
                onTap: () {
                  HapticFeedback.selectionClick();
                  context.push(AppRoutes.settings);
                },
                child: PersonAvatar(
                  name: name,
                  colorKey: user?.id ?? name,
                  radius: 24,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
