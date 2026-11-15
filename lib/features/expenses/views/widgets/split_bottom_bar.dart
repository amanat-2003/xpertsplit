import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Summary strip at the bottom of the split / payers screens.
class SplitBottomBar extends StatelessWidget {
  const SplitBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: child,
        ),
      ),
    );
  }
}

/// "₹X of ₹Y" with a coloured "left / over / all assigned" line below it.
class AmountProgress extends StatelessWidget {
  const AmountProgress({
    super.key,
    required this.headline,
    required this.status,
    required this.isOk,
    required this.isOver,
  });

  final String headline;
  final String status;
  final bool isOk;
  final bool isOver;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = isOk
        ? theme.extension<AppColors>()!.owed
        : (isOver ? scheme.error : scheme.onSurfaceVariant);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(headline, style: theme.textTheme.titleMedium),
        const SizedBox(height: 2),
        Text(status, style: theme.textTheme.bodyMedium?.copyWith(color: color)),
      ],
    );
  }
}
