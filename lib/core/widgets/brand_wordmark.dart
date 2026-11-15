import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Text logo: "XpertSplit" with a kesari dot. Swap this one widget when a real
/// logo exists.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.color = Colors.white, this.size = 24});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.headlineSmall?.copyWith(
      fontSize: size,
      fontWeight: FontWeight.w800,
      color: color,
    );
    return Semantics(
      label: 'XpertSplit',
      child: ExcludeSemantics(
        child: Text.rich(
          TextSpan(
            text: 'XpertSplit',
            style: style,
            children: [
              TextSpan(
                text: '.',
                style: style?.copyWith(color: AppPalette.kesari),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
