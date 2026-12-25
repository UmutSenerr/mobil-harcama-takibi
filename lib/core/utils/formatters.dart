import 'package:intl/intl.dart';

class AppFormatters {
  static final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 2,
  );

  static final NumberFormat _noDecimalCurrency = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 0,
  );

  static String currency(double amount, {bool showSign = false}) {
    final formatted = _currencyFormat.format(amount.abs());
    if (amount < 0) return '-$formatted';
    if (showSign && amount > 0) return '+$formatted';
    return formatted;
  }

  static String currencyCompact(double amount) {
    final abs = amount.abs();
    final prefix = amount < 0 ? '-' : '';
    if (abs >= 1000000) {
      return '$prefix₺${(abs / 1000000).toStringAsFixed(1)}M';
    }
    if (abs >= 1000) {
      return '$prefix₺${(abs / 1000).toStringAsFixed(1)}B';
    }
    return '$prefix${_noDecimalCurrency.format(abs)}';
  }

  static String shortDate(DateTime date) {
    return DateFormat('d MMM y', 'tr_TR').format(date);
  }

  static String dayMonth(DateTime date) {
    return DateFormat('d MMM', 'tr_TR').format(date);
  }

  static String monthYear(DateTime date) {
    final raw = DateFormat('MMMM y', 'tr_TR').format(date);
    if (raw.isEmpty) return raw;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  static String shortMonth(DateTime date) {
    final raw = DateFormat('MMM', 'tr_TR').format(date);
    if (raw.isEmpty) return raw;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  static String relativeDayHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;

    if (diff == 0) return 'Bugün';
    if (diff == 1) return 'Dün';
    return DateFormat('d MMMM y', 'tr_TR').format(date);
  }
}
