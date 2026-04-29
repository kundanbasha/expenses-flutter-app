import 'package:intl/intl.dart';

class Money {
  /// Format cents as the user-locale currency.
  static String format(int cents, {String? symbol}) {
    final formatter = NumberFormat.currency(
      locale: Intl.getCurrentLocale(),
      symbol: symbol,
    );
    return formatter.format(cents / 100.0);
  }

  /// Parse a user-entered string into cents. Returns null on failure.
  static int? parse(String input) {
    final cleaned = input.replaceAll(RegExp(r'[^0-9.\-]'), '');
    if (cleaned.isEmpty) return null;
    final value = double.tryParse(cleaned);
    if (value == null) return null;
    return (value * 100).round();
  }
}

class DateFormats {
  static String dayLabel(DateTime date) {
    final now = DateTime.now();
    final d = DateTime(date.year, date.month, date.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return DateFormat.EEEE().format(date);
    return DateFormat.MMMd().format(date);
  }

  static String monthYear(DateTime d) => DateFormat.yMMMM().format(d);
  static String monthDay(DateTime d) => DateFormat.MMMd().format(d);
  static String monthShort(int month) =>
      DateFormat.MMM().format(DateTime(2000, month));
  static String full(DateTime d) => DateFormat.yMMMd().add_jm().format(d);
}

class Ranges {
  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month);
  static DateTime startOfNextMonth(DateTime d) =>
      DateTime(d.year, d.month + 1);
  static DateTime startOfYear(DateTime d) => DateTime(d.year);
  static DateTime startOfNextYear(DateTime d) => DateTime(d.year + 1);
}
