import 'package:cloud_firestore/cloud_firestore.dart';

class MonthBudget {
  const MonthBudget({
    required this.id,
    this.overallCap,
    this.categoryCaps = const {},
  });

  /// Document id is `yyyy-MM`.
  final String id;
  final int? overallCap;
  final Map<String, int> categoryCaps;

  bool get hasOverall => overallCap != null && overallCap! > 0;

  int get capsSet => categoryCaps.values.where((v) => v > 0).length;

  int? capFor(String categoryId) {
    final value = categoryCaps[categoryId];
    if (value == null || value <= 0) return null;
    return value;
  }

  factory MonthBudget.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final rawCaps = data['categoryCaps'];
    final caps = <String, int>{};
    if (rawCaps is Map) {
      for (final entry in rawCaps.entries) {
        final value = entry.value;
        if (value is num) caps[entry.key.toString()] = value.toInt();
      }
    }
    return MonthBudget(
      id: doc.id,
      overallCap: (data['overallCap'] as num?)?.toInt(),
      categoryCaps: caps,
    );
  }

  Map<String, dynamic> toMap() => {
    'overallCap': overallCap,
    'categoryCaps': categoryCaps,
  };

  static String idFor(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';
}
