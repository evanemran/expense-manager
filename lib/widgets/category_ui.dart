import 'package:flutter/material.dart';

import '../models/category.dart';
import '../theme/app_colors.dart';

class CategoryIconBox extends StatelessWidget {
  const CategoryIconBox({super.key, required this.category, this.size = 44});

  final SpendCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final visual = visualFor(category);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(visual.icon, color: visual.foreground, size: size * 0.5),
    );
  }
}

class CategoryChips extends StatelessWidget {
  const CategoryChips({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onSelected,
  });

  final List<SpendCategory> categories;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final category in categories)
          GestureDetector(
            onTap: () => onSelected(category.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: category.id == selectedId
                    ? AppColors.teal
                    : AppColors.chip,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                category.name,
                style: TextStyle(
                  color: category.id == selectedId
                      ? Colors.white
                      : AppColors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class RecurringBadge extends StatelessWidget {
  const RecurringBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.teal,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'RECURRING',
        style: TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
