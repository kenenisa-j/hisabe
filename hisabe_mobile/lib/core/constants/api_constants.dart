import '../config/app_config.dart';

class ApiConstants {
  static final AppConfig _config = AppConfig.fromEnvironment();

  static String get baseUrl => _config.apiBaseUrl;
  static bool get isProduction => _config.environment == AppEnvironment.prod;

  // Endpoint routes
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String accounts = '/accounts';
  static const String transactions = '/transactions';
  static const String dashboard = '/dashboard';
  static const String categories = '/categories';
}
