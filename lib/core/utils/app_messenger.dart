import 'package:flutter/material.dart';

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
    final scheme = Theme.of(key.currentContext!).colorScheme;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? scheme.error : null,
        ),
      );
  }
}
