import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class ProgressRing extends StatelessWidget {
  final double value;
  final double size;
  final double strokeWidth;
  final Widget? child;

  const ProgressRing({
    super.key,
    required this.value,
    this.size = 56,
    this.strokeWidth = 5,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final safeValue = value.isFinite ? value.clamp(0.0, 1.0).toDouble() : 0.0;
    final scheme = Theme.of(context).colorScheme;

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: safeValue,
              strokeWidth: strokeWidth,
              strokeCap: StrokeCap.round,
              backgroundColor: scheme.surfaceContainerHighest,
              color: AppColors.gold,
            ),
          ),
          if (child != null)
            Center(child: child!)
          else
            Text(
              '${(safeValue * 100).round()}%',
              style: Theme.of(context).textTheme.labelLarge,
            ),
        ],
      ),
    );
  }
}
