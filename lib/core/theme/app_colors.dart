import 'package:flutter/material.dart';

/// Brand palette: navy (base), kesari (the one main action per screen),
/// and a muted gold (small highlights). Hand-tuned, not generated from a seed.
class AppPalette {
  const AppPalette._();

  static const Color navy = Color(0xFF14284B);
  static const Color navyLight = Color(0xFF24457F);
  static const Color kesari = Color(0xFFF28A1E);
  static const Color gold = Color(0xFFC99A2E);

  static const ColorScheme light = ColorScheme(
    brightness: Brightness.light,
    primary: navy,
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDCE4F7),
    onPrimaryContainer: Color(0xFF0C1B38),
    secondary: kesari,
    onSecondary: navy, // navy on kesari is 5.9:1, white on kesari would fail
    secondaryContainer: Color(0xFFFFE2C0),
    onSecondaryContainer: Color(0xFF4F2A00),
    tertiary: gold,
    onTertiary: Color(0xFF2B1F00),
    tertiaryContainer: Color(0xFFF7E8BC),
    onTertiaryContainer: Color(0xFF3D2E00),
    error: Color(0xFFC73A52),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFBDADF),
    onErrorContainer: Color(0xFF5E0F1E),
    surface: Color(0xFFF6F7FB),
    onSurface: Color(0xFF111A2E),
    onSurfaceVariant: Color(0xFF4A556B),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFFFFFFF),
    surfaceContainer: Color(0xFFEEF0F8),
    surfaceContainerHigh: Color(0xFFE7EAF4),
    surfaceContainerHighest: Color(0xFFE0E4F0),
    outline: Color(0xFF7A859C),
    outlineVariant: Color(0xFFD5DAE8),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF1B2740),
    onInverseSurface: Color(0xFFEEF1FA),
    inversePrimary: Color(0xFFA9BDF0),
  );

  static const ColorScheme dark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFA9BDF0),
    onPrimary: Color(0xFF0C1B38),
    primaryContainer: Color(0xFF22386B),
    onPrimaryContainer: Color(0xFFDCE4F7),
    secondary: Color(0xFFFF9B33),
    onSecondary: Color(0xFF0B1426),
    secondaryContainer: Color(0xFF4A2A08),
    onSecondaryContainer: Color(0xFFFFD9AE),
    tertiary: Color(0xFFE6C25A),
    onTertiary: Color(0xFF2B1F00),
    tertiaryContainer: Color(0xFF4A3A10),
    onTertiaryContainer: Color(0xFFF7E8BC),
    error: Color(0xFFFF7A8E),
    onError: Color(0xFF3B0A14),
    errorContainer: Color(0xFF5C1B28),
    onErrorContainer: Color(0xFFFFD9DE),
    surface: Color(0xFF0B1426),
    onSurface: Color(0xFFE8ECF7),
    onSurfaceVariant: Color(0xFFA9B3C9),
    surfaceContainerLowest: Color(0xFF070E1C),
    surfaceContainerLow: Color(0xFF12203A),
    surfaceContainer: Color(0xFF172646),
    surfaceContainerHigh: Color(0xFF1D2E52),
    surfaceContainerHighest: Color(0xFF243760),
    outline: Color(0xFF7482A0),
    outlineVariant: Color(0xFF2A3A5C),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFE8ECF7),
    onInverseSurface: Color(0xFF131F38),
    inversePrimary: Color(0xFF14284B),
  );
}

/// Meaning colours for balances. Always show them with a +/- sign and words,
/// never as colour alone.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({required this.owed, required this.owe});

  /// "You are owed" (positive balance).
  final Color owed;

  /// "You owe" (negative balance).
  final Color owe;

  static const AppColors light = AppColors(
    owed: Color(0xFF138A55),
    owe: Color(0xFFD92D20),
  );

  static const AppColors dark = AppColors(
    owed: Color(0xFF34D58A),
    owe: Color(0xFFFF4D4D),
  );

  @override
  AppColors copyWith({Color? owed, Color? owe}) =>
      AppColors(owed: owed ?? this.owed, owe: owe ?? this.owe);

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      owed: Color.lerp(owed, other.owed, t)!,
      owe: Color.lerp(owe, other.owe, t)!,
    );
  }
}
