import '../config/app_config.dart';

class ApiEndpoints {
  static String? _customBaseUrl;

  static void setCustomBaseUrl(String? url) {
    if (url != null && url.trim().isNotEmpty) {
      _customBaseUrl = url.trim();
    } else {
      _customBaseUrl = null;
    }
  }

  static String get customBaseUrl => _customBaseUrl ?? '';

  // Base URL dynamically resolved from custom override or AppConfig
  static String get baseUrl =>
      _customBaseUrl ?? AppConfig.fromEnvironment().apiBaseUrl;

  // Auth Routes
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String profile = '/auth/profile';
  static const String logout = '/auth/logout';
  static const String account = '/auth/account';

  // Core HISABE Entity Endpoints
  static const String dashboard = '/dashboard';
  static const String accounts = '/accounts';
  static const String transactions = '/transactions';
  static const String transactionsSync = '/transactions/sync';
  static const String transfers = '/transfers';
  static const String budgets = '/budgets';
  static const String goals = '/savings-goals';
  static const String debts = '/debts';
  static const String reports = '/reports';
  static const String reportsSummary = '/reports/summary';
  static const String notifications = '/notifications';

  // Phase 2 Synchronization Endpoints
  static const String syncPush = '/sync/push';
  static const String syncPull = '/sync/pull';
}
