import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_provider.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../data/budget_alert_service.dart';
import '../../data/budget_intelligence_service.dart';
import '../../domain/models/budget_intelligence.dart';

/// User-controlled budget alert preferences
final budgetAlertSettingsProvider = StateProvider<BudgetAlertSettings>((ref) {
  return const BudgetAlertSettings(
    globalEnabled: true,
    threshold50: true,
    threshold80: true,
    threshold90: true,
    threshold100: true,
    thresholdExceeded: true,
  );
});

/// Currently viewed budget month and year
final selectedBudgetMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, 1);
});

/// BudgetIntelligenceService provider
final budgetIntelligenceServiceProvider = Provider<BudgetIntelligenceService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return BudgetIntelligenceService(db: db);
});

/// BudgetAlertService provider
final budgetAlertServiceProvider = Provider<BudgetAlertService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final userId = ref.watch(currentUserIdProvider);
  final intelligenceService = ref.watch(budgetIntelligenceServiceProvider);
  return BudgetAlertService(
    db: db,
    notificationService: NotificationService(),
    userId: userId,
    intelligenceService: intelligenceService,
  );
});

/// Computed budget metrics provider for the active period
final budgetMetricsProvider = FutureProvider.autoDispose<List<BudgetMetrics>>((ref) async {
  final service = ref.watch(budgetIntelligenceServiceProvider);
  final period = ref.watch(selectedBudgetMonthProvider);

  try {
    return await service.computeBudgetMetrics(period.month, period.year);
  } catch (_) {
    return [];
  }
});

/// Financial health overview provider for the active period
final financialOverviewProvider = FutureProvider.autoDispose<FinancialOverview>((ref) async {
  final service = ref.watch(budgetIntelligenceServiceProvider);
  final period = ref.watch(selectedBudgetMonthProvider);

  try {
    return await service.computeFinancialOverview(period.month, period.year);
  } catch (_) {
    return const FinancialOverview(
      totalIncome: 0.0,
      totalExpenses: 0.0,
      netCashFlow: 0.0,
      savingsRate: 0.0,
      totalBudgetLimit: 0.0,
      totalBudgetSpent: 0.0,
      budgetUtilization: 0.0,
      averageDailySpending: 0.0,
      categoryTotals: {},
    );
  }
});

/// Spending insights provider comparing current month against prior month
final spendingInsightsProvider = FutureProvider.autoDispose<List<SpendingInsight>>((ref) async {
  final service = ref.watch(budgetIntelligenceServiceProvider);
  final period = ref.watch(selectedBudgetMonthProvider);

  try {
    return await service.computeSpendingInsights(period.month, period.year);
  } catch (_) {
    return [];
  }
});

/// Unusual category spending detection provider (requires 3 months of history)
final unusualSpendingProvider = FutureProvider.autoDispose<List<UnusualSpendingWarning>>((ref) async {
  final service = ref.watch(budgetIntelligenceServiceProvider);
  final period = ref.watch(selectedBudgetMonthProvider);

  try {
    return await service.detectUnusualSpending(period.month, period.year);
  } catch (_) {
    return [];
  }
});
