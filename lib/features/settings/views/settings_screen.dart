import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/providers/theme_mode_provider.dart';
import '../../auth/models/app_user.dart';
import '../../auth/providers/auth_provider.dart';
import 'widgets/developer_card.dart';

/// Theme choice and account actions.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Selector<AuthProvider, AppUser?>(
            selector: (_, auth) => auth.user,
            builder: (context, user, _) => Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                leading: CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: const Icon(LucideIcons.user),
                ),
                title: Text(user?.name ?? ''),
                subtitle: Text(user?.email ?? ''),
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text('Appearance', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          Selector<ThemeModeProvider, ThemeMode>(
            selector: (_, themeProvider) => themeProvider.mode,
            builder: (context, mode, _) => SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(LucideIcons.monitor),
                  label: Text('System'),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(LucideIcons.sun),
                  label: Text('Light'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(LucideIcons.moon),
                  label: Text('Dark'),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (selection) {
                HapticFeedback.selectionClick();
                context.read<ThemeModeProvider>().setMode(selection.first);
              },
            ),
          ),
          const SizedBox(height: 28),
          Text('Developer', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          const DeveloperCard(),
          const SizedBox(height: 36),
          OutlinedButton.icon(
            onPressed: () {
              HapticFeedback.lightImpact();
              context.read<AuthProvider>().signOut();
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: scheme.error,
              side: BorderSide(color: scheme.error.withValues(alpha: 0.6)),
            ),
            icon: const Icon(LucideIcons.logOut),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}
