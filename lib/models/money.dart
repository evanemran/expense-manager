import 'dart:math' as math;

import 'package:intl/intl.dart';

int decimalDigitsFor(String currencyCode) {
  try {
    return NumberFormat.simpleCurrency(name: currencyCode).decimalDigits ?? 2;
  } catch (_) {
    return 2;
  }
}

String formatMoney(int minorUnits, String currencyCode, {String? locale}) {
  final digits = decimalDigitsFor(currencyCode);
  final value = minorUnits / math.pow(10, digits);
  try {
    return NumberFormat.simpleCurrency(
      name: currencyCode,
      locale: locale,
    ).format(value);
  } catch (_) {
    return NumberFormat.currency(
      name: currencyCode,
      symbol: currencyCode,
      decimalDigits: digits,
    ).format(value);
  }
}

String currencySymbol(String currencyCode, {String? locale}) {
  try {
    final formatted = NumberFormat.simpleCurrency(
      name: currencyCode,
      locale: locale,
    ).format(0);
    return formatted.replaceAll(RegExp(r'[\d\s.,\u00A0\-]'), '').trim();
  } catch (_) {
    return currencyCode;
  }
}

int majorStringToMinor(String input, int decimalDigits) {
  final trimmed = input.trim();
  if (trimmed.isEmpty || trimmed == '.') return 0;
  final negative = trimmed.startsWith('-');
  final raw = negative ? trimmed.substring(1) : trimmed;
  final parts = raw.split('.');
  final whole = int.tryParse(parts[0].isEmpty ? '0' : parts[0]) ?? 0;
  var frac = parts.length > 1 ? parts[1] : '';
  if (decimalDigits == 0) {
    final value = whole;
    return negative ? -value : value;
  }
  if (frac.length > decimalDigits) {
    frac = frac.substring(0, decimalDigits);
  }
  frac = frac.padRight(decimalDigits, '0');
  final fracVal = frac.isEmpty ? 0 : int.parse(frac);
  final scale = math.pow(10, decimalDigits).toInt();
  final value = whole * scale + fracVal;
  return negative ? -value : value;
}

String minorToMajorString(int minorUnits, int decimalDigits) {
  if (decimalDigits == 0) return minorUnits.toString();
  final scale = math.pow(10, decimalDigits).toInt();
  final whole = minorUnits ~/ scale;
  final frac = (minorUnits.abs() % scale).toString().padLeft(decimalDigits, '0');
  final stripped = frac.replaceFirst(RegExp(r'0+$'), '');
  if (stripped.isEmpty) return whole.toString();
  return '$whole.$stripped';
}

/// Custom keypad buffer used by Add expense / amount fields.
class AmountInput {
  AmountInput({required this.decimalDigits, String initial = ''})
    : text = initial;

  final int decimalDigits;
  String text;

  int get minorUnits => majorStringToMinor(text, decimalDigits);

  bool get hasAmount => minorUnits > 0;

  void typeDigit(String digit) {
    if (digit == '.') {
      if (decimalDigits == 0) return;
      if (text.contains('.')) return;
      text = text.isEmpty ? '0.' : '$text.';
      return;
    }
    if (text.contains('.')) {
      final frac = text.split('.').last;
      if (frac.length >= decimalDigits) return;
    }
    if (text == '0' && digit != '.') {
      text = digit;
      return;
    }
    text = '$text$digit';
  }

  void backspace() {
    if (text.isEmpty) return;
    text = text.substring(0, text.length - 1);
    if (text == '0' || text == '-') text = '';
  }

  void clear() => text = '';
}
