import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Bottom navigation around the main tabs. Each tab keeps its own state.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      // Lets tab content scroll under the frosted bar.
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              // Mostly opaque, so text stays readable on any content behind it.
              color: scheme.surfaceContainerLow.withValues(alpha: 0.86),
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: (index) {
                HapticFeedback.selectionClick();
                // Tapping the active tab returns it to its first screen.
                navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                );
              },
              // Lucide is outline-only; the indicator pill and colour (set
              // in AppTheme's navigationBarTheme) carry the selected state.
              destinations: const [
                NavigationDestination(
                  icon: Icon(LucideIcons.home),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(LucideIcons.users),
                  label: 'People',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
