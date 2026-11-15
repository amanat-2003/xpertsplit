import 'package:flutter/material.dart';

/// Initial in a circle. The colour is picked from the person's id, so the same
/// person always gets the same colour and a long list is easy to scan.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    super.key,
    required this.name,
    required this.colorKey,
    this.radius = 22,
  });

  final String name;

  /// Anything stable per person, normally the id.
  final String colorKey;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pairs = [
      (scheme.primaryContainer, scheme.onPrimaryContainer),
      (scheme.secondaryContainer, scheme.onSecondaryContainer),
      (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      (scheme.surfaceContainerHighest, scheme.onSurface),
    ];
    // String.hashCode is not guaranteed stable between runs, so sum the code units.
    final index =
        colorKey.codeUnits.fold<int>(0, (sum, unit) => sum + unit) %
        pairs.length;
    final (background, foreground) = pairs[index];
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first.toUpperCase();

    return CircleAvatar(
      radius: radius,
      backgroundColor: background,
      foregroundColor: foreground,
      child: Text(
        initial,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
          // Small avatars (e.g. in chips) need a smaller letter to stay inside.
          fontSize: radius < 18 ? radius * 0.95 : null,
        ),
      ),
    );
  }
}
