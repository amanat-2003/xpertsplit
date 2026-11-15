import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'logo_mark.dart';

/// Logo mark followed by the "XpertSplit" wordmark with a kesari dot.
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
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            LogoMark(color: color, height: size * 1.1),
            SizedBox(width: size * 0.4),
            Text.rich(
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
          ],
        ),
      ),
    );
  }
}
