import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// ISO 4217 code from the device locale. Locked onto the user profile at signup.
String currencyCodeFromLocale([Locale? locale]) {
  final loc = locale ?? WidgetsBinding.instance.platformDispatcher.locale;
  try {
    final code = NumberFormat.simpleCurrency(
      locale: loc.toString(),
    ).currencyName;
    if (code != null && code.length == 3) return code.toUpperCase();
  } catch (_) {}
  try {
    final code = NumberFormat.simpleCurrency(
      locale: loc.languageCode,
    ).currencyName;
    if (code != null && code.length == 3) return code.toUpperCase();
  } catch (_) {}
  return 'USD';
}
