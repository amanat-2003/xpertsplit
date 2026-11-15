import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Placeholder card shown during the first load.
class PeopleListShimmer extends StatelessWidget {
  const PeopleListShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final block = scheme.surfaceContainerHighest;

    Widget bar(double widthFactor) => FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: Container(
        height: 16,
        decoration: BoxDecoration(
          color: block,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: Card(
        child: Shimmer.fromColors(
          baseColor: block,
          highlightColor: scheme.surfaceContainerLow,
          child: Column(
            children: [
              for (var i = 0; i < 5; i++)
                ListTile(
                  minTileHeight: 68,
                  leading: CircleAvatar(radius: 22, backgroundColor: block),
                  title: bar(i.isEven ? 0.5 : 0.35),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
