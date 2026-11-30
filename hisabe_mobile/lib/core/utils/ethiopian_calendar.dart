import 'package:intl/intl.dart';

import '../../features/settings/presentation/providers/regional_provider.dart';

/// Represents a date in the Ethiopian Calendar (13 months: 12 x 30 days + Pagume 5/6 days).
class EthiopianDate {
  final int year;
  final int month; // 1..13
  final int day; // 1..30 (or 1..6 for month 13)

  const EthiopianDate({
    required this.year,
    required this.month,
    required this.day,
  });

  static const List<String> _monthsEn = [
    'Meskerem',
    'Tikimt',
    'Hidar',
    'Tahsas',
    'Tir',
    'Yekatit',
    'Megabit',
    'Miazia',
    'Ginbot',
    'Sene',
    'Hamle',
    'Nehase',
    'Pagume',
  ];

  static const List<String> _monthsAm = [
    'መስከረም',
    'ጥቅምት',
    'ኅዳር',
    'ታኅሣሥ',
    'ጥር',
    'የካቲት',
    'መጋቢት',
    'ሚያዝያ',
    'ግንቦት',
    'ሰኔ',
    'ሐምሌ',
    'ነሐሴ',
    'ጳጉሜ',
  ];

  static const List<String> _monthsOm = [
    'Fuulbana',
    'Onkololeessa',
    'Sadaasa',
    'Muddee',
    'Amajjii',
    'Guraandhala',
    'Bitootessa',
    'Ebila',
    'Caamsaa',
    'Waxabajjii',
    'Adoolessa',
    'Hagayya',
    'Qaammee',
  ];

  String monthName(AppLanguage language) {
    final idx = (month - 1).clamp(0, 12);
    switch (language) {
      case AppLanguage.amharic:
        return _monthsAm[idx];
      case AppLanguage.afaanOromoo:
        return _monthsOm[idx];
      case AppLanguage.english:
        return _monthsEn[idx];
    }
  }

  /// Converts a Gregorian [DateTime] to [EthiopianDate] using Julian Day Number.
  factory EthiopianDate.fromGregorian(DateTime date) {
    final jdn = _gregorianToJdn(date.year, date.month, date.day);
    // Ethiopian epoch in JDN: Meskerem 1, 1 EC = August 29, 8 CE (Julian) = JDN 1724221
    const int ethiopicEpoch = 1723856;
    final int r = (jdn - ethiopicEpoch) % 1461;
    final int n = (r % 365) + 365 * (r ~/ 1460);

    final int year = 4 * ((jdn - ethiopicEpoch) ~/ 1461) +
        (r ~/ 365) -
        (r ~/ 1460);
    final int month = (n ~/ 30) + 1;
    final int day = (n % 30) + 1;

    return EthiopianDate(year: year, month: month, day: day);
  }

  static int _gregorianToJdn(int year, int month, int day) {
    final int a = (14 - month) ~/ 12;
    final int y = year + 4800 - a;
    final int m = month + 12 * a - 3;
    return day +
        ((153 * m + 2) ~/ 5) +
        365 * y +
        (y ~/ 4) -
        (y ~/ 100) +
        (y ~/ 400) -
        32045;
  }

  String format(String dateFormat, AppLanguage language) {
    final mm = month.toString().padLeft(2, '0');
    final dd = day.toString().padLeft(2, '0');
    switch (dateFormat) {
      case 'dd/MM/yyyy':
        return '$dd/$mm/$year';
      case 'yyyy-MM-dd':
        return '$year-$mm-$dd';
      case 'MMM d, yyyy':
      default:
        return '${monthName(language)} $day, $year';
    }
  }
}

/// Formats [date] according to [RegionalSettings] (Gregorian or Ethiopian Calendar).
String formatAppDate(DateTime date, RegionalSettings settings) {
  if (settings.calendar == AppCalendar.ethiopian) {
    final ec = EthiopianDate.fromGregorian(date);
    return ec.format(settings.dateFormat, settings.language);
  }
  return DateFormat(settings.dateFormat).format(date);
}
