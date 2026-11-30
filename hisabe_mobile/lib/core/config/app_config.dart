import 'package:flutter/foundation.dart';

enum AppEnvironment { dev, prod }

class AppConfig {
  final AppEnvironment environment;
  final String apiBaseUrl;

  const AppConfig({required this.environment, required this.apiBaseUrl});

  /// Reads compile-time environment flags provided via `--dart-define`
  ///
  /// Examples:
  /// Dev (USB with adb reverse): flutter run --dart-define=API_URL=http://localhost:3000/api/v1
  /// Dev (LAN IP):              flutter run --dart-define=API_URL=http://10.190.7.37:3000/api/v1
  /// Prod:                      flutter run --dart-define=ENV=prod --dart-define=API_URL=https://api.hisabe.app/api/v1
  factory AppConfig.fromEnvironment() {
    const envString = String.fromEnvironment('ENV', defaultValue: '');
    const customApiUrl = String.fromEnvironment('API_URL', defaultValue: '');
    const customApiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: '');

    // In release mode (or when explicitly requested), always default to production
    final isProd = envString == 'prod' || (envString.isEmpty && kReleaseMode);
    final environment = isProd ? AppEnvironment.prod : AppEnvironment.dev;

    final resolvedCustom = customApiUrl.isNotEmpty
        ? customApiUrl
        : customApiBaseUrl;

    // Production / Release builds use the secure deployed API URL.
    // Local host is only used in explicit development / debug mode.
    final baseUrl = resolvedCustom.isNotEmpty
        ? resolvedCustom
        : (isProd
            ? 'https://api.hisabe.app/api/v1'
            : 'http://10.16.206.11:3000/api/v1');

    return AppConfig(environment: environment, apiBaseUrl: baseUrl);
  }
}
