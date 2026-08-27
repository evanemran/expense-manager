import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class SpendCategory {
  const SpendCategory({
    required this.id,
    required this.name,
    required this.color,
    required this.icon,
    required this.sortOrder,
    required this.isArchived,
    required this.isDefault,
  });

  final String id;
  final String name;
  final int color;
  final String icon;
  final int sortOrder;
  final bool isArchived;
  final bool isDefault;

  Color get background => Color(color);

  factory SpendCategory.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return SpendCategory(
      id: doc.id,
      name: (data['name'] as String?) ?? 'Other',
      color: (data['color'] as num?)?.toInt() ?? 0xFFE5E5E5,
      icon: (data['icon'] as String?) ?? 'other',
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      isArchived: data['isArchived'] as bool? ?? false,
      isDefault: data['isDefault'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'color': color,
    'icon': icon,
    'sortOrder': sortOrder,
    'isArchived': isArchived,
    'isDefault': isDefault,
  };
}

class CategoryVisual {
  const CategoryVisual({
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
}

CategoryVisual visualFor(SpendCategory category) =>
    visualForIconKey(category.icon, fallbackColor: category.background);

CategoryVisual visualForIconKey(String key, {Color? fallbackColor}) {
  switch (key) {
    case 'food':
      return const CategoryVisual(
        icon: Icons.restaurant,
        background: Color(0xFFF6DFD0),
        foreground: Color(0xFF8A4B2A),
      );
    case 'transport':
      return const CategoryVisual(
        icon: Icons.airport_shuttle,
        background: Color(0xFFD5E6F3),
        foreground: Color(0xFF2A5A86),
      );
    case 'shopping':
      return const CategoryVisual(
        icon: Icons.shopping_bag_outlined,
        background: Color(0xFFF7D5E1),
        foreground: Color(0xFF8A3A5A),
      );
    case 'bills':
      return const CategoryVisual(
        icon: Icons.lightbulb_outline,
        background: Color(0xFFF6E7B4),
        foreground: Color(0xFF8A6A12),
      );
    case 'health':
      return const CategoryVisual(
        icon: Icons.add,
        background: Color(0xFFF5C9C9),
        foreground: Color(0xFFB33A3A),
      );
    case 'fun':
      return const CategoryVisual(
        icon: Icons.celebration_outlined,
        background: Color(0xFFE6D6F5),
        foreground: Color(0xFF6A3A8A),
      );
    default:
      return CategoryVisual(
        icon: Icons.circle,
        background: fallbackColor ?? const Color(0xFFE5E4DC),
        foreground: const Color(0xFF6A6A64),
      );
  }
}

class DefaultCategorySeed {
  const DefaultCategorySeed({
    required this.id,
    required this.name,
    required this.color,
    required this.icon,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final int color;
  final String icon;
  final int sortOrder;

  Map<String, dynamic> toMap() => {
    'name': name,
    'color': color,
    'icon': icon,
    'sortOrder': sortOrder,
    'isArchived': false,
    'isDefault': true,
  };
}

const defaultCategorySeeds = <DefaultCategorySeed>[
  DefaultCategorySeed(
    id: 'food',
    name: 'Food',
    color: 0xFFF6DFD0,
    icon: 'food',
    sortOrder: 0,
  ),
  DefaultCategorySeed(
    id: 'transport',
    name: 'Transport',
    color: 0xFFD5E6F3,
    icon: 'transport',
    sortOrder: 1,
  ),
  DefaultCategorySeed(
    id: 'shopping',
    name: 'Shopping',
    color: 0xFFF7D5E1,
    icon: 'shopping',
    sortOrder: 2,
  ),
  DefaultCategorySeed(
    id: 'bills',
    name: 'Bills',
    color: 0xFFF6E7B4,
    icon: 'bills',
    sortOrder: 3,
  ),
  DefaultCategorySeed(
    id: 'health',
    name: 'Health',
    color: 0xFFF5C9C9,
    icon: 'health',
    sortOrder: 4,
  ),
  DefaultCategorySeed(
    id: 'fun',
    name: 'Fun',
    color: 0xFFE6D6F5,
    icon: 'fun',
    sortOrder: 5,
  ),
  DefaultCategorySeed(
    id: 'other',
    name: 'Other',
    color: 0xFFE5E4DC,
    icon: 'other',
    sortOrder: 6,
  ),
];
