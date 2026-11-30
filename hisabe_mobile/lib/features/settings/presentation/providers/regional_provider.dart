import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum AppLanguage {
  english('en', 'English'),
  amharic('am', 'አማርኛ (Amharic)'),
  afaanOromoo('om', 'Afaan Oromoo');

  final String code;
  final String label;
  const AppLanguage(this.code, this.label);
}

enum AppCurrency {
  etb('ETB', 'ETB (Ethiopian Birr)'),
  usd('USD', 'USD (US Dollar)'),
  eur('EUR', 'EUR (Euro)');

  final String code;
  final String label;
  const AppCurrency(this.code, this.label);
}

enum AppCalendar {
  gregorian('gregorian', 'Gregorian Calendar (G.C.)'),
  ethiopian('ethiopian', 'Ethiopian Calendar (E.C. / የኢትዮጵያ ዘመን)');

  final String code;
  final String label;
  const AppCalendar(this.code, this.label);
}

class RegionalSettings {
  final AppLanguage language;
  final AppCurrency currency;
  final String dateFormat; // e.g., 'dd/MM/yyyy' or 'MMM d, yyyy'
  final AppCalendar calendar;

  const RegionalSettings({
    this.language = AppLanguage.english,
    this.currency = AppCurrency.etb,
    this.dateFormat = 'MMM d, yyyy',
    this.calendar = AppCalendar.gregorian,
  });

  RegionalSettings copyWith({
    AppLanguage? language,
    AppCurrency? currency,
    String? dateFormat,
    AppCalendar? calendar,
  }) {
    return RegionalSettings(
      language: language ?? this.language,
      currency: currency ?? this.currency,
      dateFormat: dateFormat ?? this.dateFormat,
      calendar: calendar ?? this.calendar,
    );
  }
}

class RegionalNotifier extends StateNotifier<RegionalSettings> {
  static const _langKey = 'hisabe_language';
  static const _currKey = 'hisabe_currency';
  static const _dateKey = 'hisabe_date_format';
  static const _calKey = 'hisabe_calendar';
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  RegionalNotifier() : super(const RegionalSettings()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final langCode = await _storage.read(key: _langKey);
      final currCode = await _storage.read(key: _currKey);
      final dateFmt = await _storage.read(key: _dateKey);
      final calCode = await _storage.read(key: _calKey);

      state = state.copyWith(
        language: langCode != null
            ? AppLanguage.values.firstWhere(
                (l) => l.code == langCode,
                orElse: () => AppLanguage.english,
              )
            : null,
        currency: currCode != null
            ? AppCurrency.values.firstWhere(
                (c) => c.code == currCode,
                orElse: () => AppCurrency.etb,
              )
            : null,
        dateFormat: dateFmt,
        calendar: calCode != null
            ? AppCalendar.values.firstWhere(
                (c) => c.code == calCode,
                orElse: () => AppCalendar.gregorian,
              )
            : null,
      );
    } catch (_) {}
  }

  Future<void> setLanguage(AppLanguage language) async {
    state = state.copyWith(language: language);
    try {
      await _storage.write(key: _langKey, value: language.code);
    } catch (_) {}
  }

  Future<void> setCurrency(AppCurrency currency) async {
    state = state.copyWith(currency: currency);
    try {
      await _storage.write(key: _currKey, value: currency.code);
    } catch (_) {}
  }

  Future<void> setDateFormat(String format) async {
    state = state.copyWith(dateFormat: format);
    try {
      await _storage.write(key: _dateKey, value: format);
    } catch (_) {}
  }

  Future<void> setCalendar(AppCalendar calendar) async {
    state = state.copyWith(calendar: calendar);
    try {
      await _storage.write(key: _calKey, value: calendar.code);
    } catch (_) {}
  }
}

final regionalSettingsProvider =
    StateNotifierProvider<RegionalNotifier, RegionalSettings>((ref) {
      return RegionalNotifier();
    });
