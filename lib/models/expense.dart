import 'package:cloud_firestore/cloud_firestore.dart';

enum ExpenseSource { manual, recurring }

class Expense {
  const Expense({
    required this.id,
    required this.amount,
    required this.currency,
    required this.categoryId,
    required this.date,
    required this.source,
    this.note,
    this.recurringSeriesId,
  });

  final String id;
  final int amount;
  final String currency;
  final String categoryId;
  final DateTime date;
  final ExpenseSource source;
  final String? note;
  final String? recurringSeriesId;

  bool get isRecurring =>
      source == ExpenseSource.recurring ||
      (recurringSeriesId != null && recurringSeriesId!.isNotEmpty);

  factory Expense.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final sourceRaw = data['source'] as String? ?? 'manual';
    return Expense(
      id: doc.id,
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      currency: (data['currency'] as String?) ?? 'USD',
      categoryId: (data['categoryId'] as String?) ?? 'other',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      source: sourceRaw == 'recurring'
          ? ExpenseSource.recurring
          : ExpenseSource.manual,
      note: data['note'] as String?,
      recurringSeriesId: data['recurringSeriesId'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'amount': amount,
    'currency': currency,
    'categoryId': categoryId,
    'date': Timestamp.fromDate(date),
    'source': source == ExpenseSource.recurring ? 'recurring' : 'manual',
    if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
    if (recurringSeriesId != null) 'recurringSeriesId': recurringSeriesId,
  };
}
