import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// First-load placeholder: a summary-card block and a few row bars.
class BalancesShimmer extends StatelessWidget {
  const BalancesShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final block = scheme.surfaceContainerHighest;

    Widget box(double height, [double radius = 12]) => Container(
      height: height,
      decoration: BoxDecoration(
        color: block,
        borderRadius: BorderRadius.circular(radius),
      ),
    );

    return Shimmer.fromColors(
      baseColor: block,
      highlightColor: scheme.surfaceContainerLow,
      child: Column(
        children: [
          box(150, 20),
          const SizedBox(height: 28),
          for (var i = 0; i < 3; i++) ...[box(56), const SizedBox(height: 12)],
        ],
      ),
    );
  }
}
