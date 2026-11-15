import 'package:flutter/material.dart';

/// Shuttle for Hero flights between two differently sized widgets (a list row
/// and a header card). The default shuttle squeezes the destination into the
/// in-flight rectangle and can overflow; this one clips instead, and wraps in a
/// transparent Material so text never gets the yellow debug underline.
Widget safeHeroFlight(
  BuildContext flightContext,
  Animation<double> animation,
  HeroFlightDirection direction,
  BuildContext fromHeroContext,
  BuildContext toHeroContext,
) {
  final toHero = toHeroContext.widget as Hero;
  return Material(
    type: MaterialType.transparency,
    child: ClipRect(
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minHeight: 0,
        maxHeight: double.infinity,
        child: toHero.child,
      ),
    ),
  );
}
