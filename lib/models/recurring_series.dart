import 'package:cloud_firestore/cloud_firestore.dart';

enum RecurringFrequency { weekly, monthly }

class RecurringSeries {
  const RecurringSeries({
    required this.id,
    required this.name,
    required this.amount,
    required this.categoryId,
    required this.frequency,
    required this.nextDate,
    required this.isActive,
  });

  final String id;
  final String name;
  final int amount;
  final String categoryId;
  final RecurringFrequency frequency;
  final DateTime nextDate;
  final bool isActive;

  factory RecurringSeries.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final freqRaw = data['frequency'] as String? ?? 'monthly';
    return RecurringSeries(
      id: doc.id,
      name: (data['name'] as String?) ?? '',
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      categoryId: (data['categoryId'] as String?) ?? 'other',
      frequency: freqRaw == 'weekly'
          ? RecurringFrequency.weekly
          : RecurringFrequency.monthly,
      nextDate: (data['nextDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: data['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'amount': amount,
    'categoryId': categoryId,
    'frequency': frequency == RecurringFrequency.weekly ? 'weekly' : 'monthly',
    'nextDate': Timestamp.fromDate(DateTime(nextDate.year, nextDate.month, nextDate.day)),
    'isActive': isActive,
  };
}
