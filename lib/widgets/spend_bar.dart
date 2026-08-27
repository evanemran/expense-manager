import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class SpendBar extends StatelessWidget {
  const SpendBar({
    super.key,
    required this.progress,
    this.over = false,
    this.height = 8,
  });

  final double progress;
  final bool over;
  final double height;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.isNaN ? 0.0 : progress.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.creamDeep),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: over ? 1 : clamped,
              child: ColoredBox(color: over ? AppColors.over : AppColors.teal),
            ),
          ],
        ),
      ),
    );
  }
}
