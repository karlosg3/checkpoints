import 'package:intl/intl.dart';

import '../constants/app_constants.dart';

class AppFormatters {
  AppFormatters._();

  static final NumberFormat _intFormat = NumberFormat('#,##0');
  static final NumberFormat _decimalFormat = NumberFormat('#,##0.##');

  static String formatMetric(double value) {
    if ((value - value.roundToDouble()).abs() < 0.0001) {
      return _intFormat.format(value.round());
    }
    return _decimalFormat.format(value);
  }

  static String formatMetricWithUnit(double value, String unit) {
    final formatted = formatMetric(value);
    final trimmed = unit.trim();
    if (trimmed.isEmpty) return formatted;
    if (trimmed == r'$' || trimmed == '€') {
      return '$trimmed$formatted';
    }
    return '$formatted $trimmed';
  }

  static String formatPercent(double percent) {
    if (percent >= 100 || percent == 0) {
      return '${percent.round()}%';
    }
    return '${percent.toStringAsFixed(percent < 10 ? 1 : 0)}%';
  }

  static String formatShortDate(DateTime date) {
    final month = AppConstants.shortMonthName(date.month).toLowerCase();
    return '${date.day} $month ${date.year}';
  }

  static String formatDateTime(DateTime date) {
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    return '${formatShortDate(date)} · $hh:$mm';
  }
}
