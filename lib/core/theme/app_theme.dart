import 'package:flutter/material.dart';

/// Single place for the app look. Accent colour comes from one seed.
class AppTheme {
  const AppTheme._();

  static const Color _seed = Colors.teal;

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: _seed),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    );
  }
}
