import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Global Snackbars, usable from providers without a BuildContext.
class AppMessenger {
  const AppMessenger._();

  static final GlobalKey<ScaffoldMessengerState> key =
      GlobalKey<ScaffoldMessengerState>();

  static void showError(String message) => _show(message, isError: true);

  static void showInfo(String message) => _show(message, isError: false);

  static void _show(String message, {required bool isError}) {
    final messenger = key.currentState;
    if (messenger == null) return;
    final theme = Theme.of(key.currentContext!);
    final scheme = theme.colorScheme;
    final background = isError ? scheme.errorContainer : scheme.inverseSurface;
    final foreground = isError
        ? scheme.onErrorContainer
        : scheme.onInverseSurface;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: background,
          content: Row(
            children: [
              Icon(
                isError ? LucideIcons.alertCircle : LucideIcons.info,
                color: foreground,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
