import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/widgets/tap_scale.dart';
import '../../expenses/views/expense_form_screen.dart';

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
      // Add expense is the main action on Home and Activity. People (tab 2)
      // has its own "Add person" button.
      floatingActionButton: navigationShell.currentIndex == 2
          ? null
          : TapScale(
              child: FloatingActionButton.extended(
                // People tab keeps its own FAB alive in the tab stack; two
                // FABs with the default hero tag crash route transitions.
                heroTag: 'add-expense-fab',
                onPressed: () {
                  HapticFeedback.lightImpact();
                  appLogger.logBlue(
                    'HomeShell: Add expense FAB pressed '
                    '(tab ${navigationShell.currentIndex})',
                  );
                  openExpenseForm(context);
                },
                icon: const Icon(LucideIcons.plus),
                label: const Text('Add expense'),
              ),
            ),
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
                appLogger.logOrange('HomeShell: tab $index selected');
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
                  icon: Icon(LucideIcons.receipt),
                  label: 'Activity',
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
