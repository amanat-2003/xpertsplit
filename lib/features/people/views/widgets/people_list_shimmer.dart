import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Placeholder rows shown during the first load.
class PeopleListShimmer extends StatelessWidget {
  const PeopleListShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final box = DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
    );

    return Shimmer.fromColors(
      baseColor: scheme.surfaceContainerHighest,
      highlightColor: scheme.surface,
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 6,
        itemBuilder: (_, _) => ListTile(
          leading: const CircleAvatar(),
          title: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: 0.5,
            child: SizedBox(height: 16, child: box),
          ),
        ),
      ),
    );
  }
}
