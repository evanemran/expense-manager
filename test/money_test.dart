import 'package:expense_manager/data/dates.dart';
import 'package:expense_manager/models/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AmountInput', () {
    test('types whole amounts into minor units', () {
      final input = AmountInput(decimalDigits: 2);
      input.typeDigit('4');
      input.typeDigit('5');
      input.typeDigit('0');
      expect(input.text, '450');
      expect(input.minorUnits, 45000);
      expect(input.hasAmount, isTrue);
    });

    test('respects decimal digit limit', () {
      final input = AmountInput(decimalDigits: 2);
      input.typeDigit('1');
      input.typeDigit('.');
      input.typeDigit('2');
      input.typeDigit('5');
      input.typeDigit('9');
      expect(input.text, '1.25');
      expect(input.minorUnits, 125);
    });

    test('backspace and zero-decimal currencies', () {
      final yen = AmountInput(decimalDigits: 0);
      yen.typeDigit('1');
      yen.typeDigit('2');
      yen.typeDigit('.');
      expect(yen.text, '12');
      expect(yen.minorUnits, 12);
      yen.backspace();
      expect(yen.minorUnits, 1);
    });
  });

  group('formatMoney', () {
    test('does not hardcode BDT and formats from ISO code', () {
      expect(formatMoney(45000, 'USD'), contains('450'));
      expect(formatMoney(0, 'USD'), isNot(contains('৳')));
      final usd = formatMoney(199, 'USD');
      expect(usd, isNot(contains('BDT')));
    });
  });

  group('dates', () {
    test('clamps month addition', () {
      expect(addMonthsClamped(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
      expect(addMonthsClamped(DateTime(2024, 1, 31), 1), DateTime(2024, 2, 29));
    });
  });
}
