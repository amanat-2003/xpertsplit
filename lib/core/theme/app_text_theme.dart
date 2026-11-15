import 'package:flutter/material.dart';

/// Plus Jakarta Sans scale. Big sizes are heavy with tight tracking, rows and
/// body text are calmer. Colours come from the ColorScheme, not from here.
class AppTextTheme {
  const AppTextTheme._();

  static const String fontFamily = 'PlusJakartaSans';

  static TextStyle _s(
    double size,
    FontWeight weight, {
    double spacing = 0,
    double height = 1.3,
  }) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: weight,
    letterSpacing: spacing,
    height: height,
  );

  static final TextTheme textTheme = TextTheme(
    displayLarge: _s(52, FontWeight.w800, spacing: -1.5, height: 1.1),
    displayMedium: _s(42, FontWeight.w800, spacing: -1.2, height: 1.12),
    displaySmall: _s(34, FontWeight.w800, spacing: -0.9, height: 1.15),
    headlineLarge: _s(30, FontWeight.w800, spacing: -0.7, height: 1.2),
    headlineMedium: _s(28, FontWeight.w800, spacing: -0.6, height: 1.2),
    headlineSmall: _s(24, FontWeight.w700, spacing: -0.4, height: 1.25),
    titleLarge: _s(20, FontWeight.w700, spacing: -0.2),
    titleMedium: _s(16, FontWeight.w600, spacing: -0.1, height: 1.4),
    titleSmall: _s(14, FontWeight.w600, height: 1.4),
    bodyLarge: _s(16, FontWeight.w400, height: 1.5),
    bodyMedium: _s(14, FontWeight.w400, height: 1.5),
    bodySmall: _s(12, FontWeight.w400, height: 1.45),
    labelLarge: _s(14, FontWeight.w700, spacing: 0.1),
    labelMedium: _s(12, FontWeight.w600, spacing: 0.2),
    labelSmall: _s(11, FontWeight.w600, spacing: 0.3),
  );
}
