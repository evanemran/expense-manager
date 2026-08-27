import 'package:expense_manager/data/recurring_catchup.dart';
import 'package:expense_manager/models/recurring_series.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('recurringExpenseId', () {
    test('is stable for series + due date', () {
      final a = recurringExpenseId('abc', DateTime(2026, 8, 27, 18, 5));
      final b = recurringExpenseId('abc', DateTime(2026, 8, 27, 1));
      expect(a, 'abc_2026-08-27');
      expect(a, b);
    });
  });

  group('dueDatesUntil', () {
    test('does not invent dates after today', () {
      final dues = dueDatesUntil(
        nextDate: DateTime(2026, 8, 27),
        today: DateTime(2026, 8, 27),
        frequency: RecurringFrequency.monthly,
      );
      expect(dues, [DateTime(2026, 8, 27)]);
    });

    test('catches up weekly gaps without duplicating', () {
      final dues = dueDatesUntil(
        nextDate: DateTime(2026, 8, 6),
        today: DateTime(2026, 8, 27),
        frequency: RecurringFrequency.weekly,
      );
      expect(dues, [
        DateTime(2026, 8, 6),
        DateTime(2026, 8, 13),
        DateTime(2026, 8, 20),
        DateTime(2026, 8, 27),
      ]);
      final ids = dues.map((d) => recurringExpenseId('netflix', d)).toSet();
      expect(ids.length, dues.length);
    });

    test('is empty when nextDate is in the future', () {
      expect(
        dueDatesUntil(
          nextDate: DateTime(2026, 9, 1),
          today: DateTime(2026, 8, 27),
          frequency: RecurringFrequency.monthly,
        ),
        isEmpty,
      );
    });
  });
}
