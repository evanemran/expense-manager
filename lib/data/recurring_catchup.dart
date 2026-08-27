import '../models/recurring_series.dart';
import 'dates.dart';

/// Deterministic expense id so catch-up is idempotent across app opens.
String recurringExpenseId(String seriesId, DateTime dueDate) {
  final d = dateOnly(dueDate);
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${seriesId}_$y-$m-$day';
}

DateTime advanceRecurring(DateTime date, RecurringFrequency frequency) {
  final d = dateOnly(date);
  switch (frequency) {
    case RecurringFrequency.weekly:
      return d.add(const Duration(days: 7));
    case RecurringFrequency.monthly:
      return addMonthsClamped(d, 1);
  }
}

/// Due dates inclusive of [nextDate] up through [today], never inventing extras.
List<DateTime> dueDatesUntil({
  required DateTime nextDate,
  required DateTime today,
  required RecurringFrequency frequency,
  int maxOccurrences = 36,
}) {
  final dates = <DateTime>[];
  var cursor = dateOnly(nextDate);
  final end = dateOnly(today);
  while (!cursor.isAfter(end) && dates.length < maxOccurrences) {
    dates.add(cursor);
    cursor = advanceRecurring(cursor, frequency);
  }
  return dates;
}
