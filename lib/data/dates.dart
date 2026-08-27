DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime startOfDay(DateTime date) => dateOnly(date);

DateTime endOfDay(DateTime date) =>
    DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

DateTime startOfWeekMonday(DateTime date) {
  final day = dateOnly(date);
  return day.subtract(Duration(days: day.weekday - 1));
}

DateTime startOfMonth(DateTime date) => DateTime(date.year, date.month, 1);

DateTime addMonthsClamped(DateTime date, int months) {
  final target = DateTime(date.year, date.month + months, 1);
  final lastDay = DateTime(target.year, target.month + 1, 0).day;
  final day = date.day < lastDay ? date.day : lastDay;
  return DateTime(target.year, target.month, day);
}
