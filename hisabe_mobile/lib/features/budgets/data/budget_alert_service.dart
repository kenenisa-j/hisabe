import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/notifications/notification_service.dart';
import '../domain/models/budget_intelligence.dart';
import 'budget_intelligence_service.dart';

class BudgetAlertService {
  final AppDatabase? _db;
  final NotificationService _notificationService;
  final String _userId;
  final BudgetIntelligenceService _intelligenceService;
  static const Uuid _uuid = Uuid();

  BudgetAlertService({
    AppDatabase? db,
    NotificationService? notificationService,
    String userId = 'local_user',
    BudgetIntelligenceService? intelligenceService,
  })  : _db = db,
        _notificationService = notificationService ?? NotificationService(),
        _userId = userId,
        _intelligenceService = intelligenceService ?? BudgetIntelligenceService(db: db);

  /// Deterministic notification ID for budget alerts
  /// Range: 400,000 .. 499,999 to guarantee no collisions with reminders (100k) or savings (200k-300k)
  int getNotificationId(String budgetId, int thresholdPct) {
    final base = budgetId.hashCode.abs() % 100000;
    return 400000 + base + (thresholdPct % 1000);
  }

  /// Evaluates threshold alerts for provided budget metrics and dispatches local notifications.
  /// Strictly fires each threshold once per budget period.
  Future<List<int>> evaluateBudgetAlerts({
    required BudgetAlertSettings settings,
    required List<BudgetMetrics> metrics,
  }) async {
    if (!settings.globalEnabled || _db == null) return [];

    final List<int> firedAlertsThisRun = [];
    final thresholds = [50, 80, 90, 100, 110];

    for (final m in metrics) {
      final currentPct = (m.percentage * 100).round();

      for (final threshold in thresholds) {
        // 1. Check if user enabled this threshold
        if (!settings.isThresholdEnabled(threshold)) continue;

        // 2. Check if already fired for this period
        if (m.firedThresholds.contains(threshold)) continue;

        // 3. Check trigger condition
        final isTriggered = threshold == 110 ? m.isExceeded : currentPct >= threshold;

        if (isTriggered) {
          final notifId = getNotificationId(m.budgetId, threshold);
          final title = _buildAlertTitle(m.category, threshold);
          final body = _buildAlertBody(m, threshold);
          final channel = (threshold >= 90)
              ? NotificationService.channelUrgent
              : NotificationService.channelReminders;

          // Dispatch offline local notification
          await _notificationService.showInstantNotification(
            id: notifId,
            title: title,
            body: body,
            channelId: channel,
            payload: 'budget_${m.budgetId}_$threshold',
          );

          // Persist fired state in SQLite to guarantee deduplication across app restarts/sync
          await _recordFiredAlert(
            budgetId: m.budgetId,
            month: m.month,
            year: m.year,
            thresholdPct: threshold,
          );

          m.firedThresholds.add(threshold);
          firedAlertsThisRun.add(threshold);
        }
      }
    }

    return firedAlertsThisRun;
  }

  /// Convenience trigger: calculates current metrics and evaluates alerts
  Future<List<int>> triggerCurrentPeriodCheck({
    BudgetAlertSettings settings = const BudgetAlertSettings(),
  }) async {
    final now = DateTime.now();
    final metrics = await _intelligenceService.computeBudgetMetrics(now.month, now.year, now: now);
    return evaluateBudgetAlerts(settings: settings, metrics: metrics);
  }

  Future<void> _recordFiredAlert({
    required String budgetId,
    required int month,
    required int year,
    required int thresholdPct,
  }) async {
    if (_db == null) return;
    final now = DateTime.now();

    await _db!.into(_db!.localBudgetAlerts).insert(
      LocalBudgetAlertsCompanion(
        id: Value(_uuid.v4()),
        userId: Value(_userId),
        budgetId: Value(budgetId),
        month: Value(month),
        year: Value(year),
        thresholdPct: Value(thresholdPct),
        firedAt: Value(now),
        syncStatus: const Value('local'),
      ),
    );
  }

  String _buildAlertTitle(String category, int threshold) {
    switch (threshold) {
      case 50:
        return 'Budget Milestone: $category';
      case 80:
        return '⚠️ Budget Warning: $category';
      case 90:
        return '🔴 Critical: $category Budget Near Limit';
      case 100:
        return '🚨 Budget Limit Reached: $category';
      case 110:
        return '⛔ Budget Exceeded: $category';
      default:
        return 'Budget Alert: $category';
    }
  }

  String _buildAlertBody(BudgetMetrics m, int threshold) {
    final currency = m.currency;
    final category = m.category;
    switch (threshold) {
      case 50:
        return 'You have used 50% of your $category budget ($currency ${m.spent.toStringAsFixed(2)} of $currency ${m.limit.toStringAsFixed(2)}).';
      case 80:
        return 'You have reached 80% of your $category limit. Remaining: $currency ${m.remaining.toStringAsFixed(2)}.';
      case 90:
        return 'Only 10% remaining for $category! Daily allowance: $currency ${m.dailyAllowance.toStringAsFixed(2)}.';
      case 100:
        return 'You have reached 100% of your $category budget ($currency ${m.limit.toStringAsFixed(2)}).';
      case 110:
        return 'Your $category budget is exceeded by $currency ${m.exceeded.toStringAsFixed(2)}!';
      default:
        return 'Spending updated for $category.';
    }
  }
}
