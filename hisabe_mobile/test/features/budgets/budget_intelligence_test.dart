import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/core/database/app_database.dart';
import 'package:hisabe_mobile/core/notifications/notification_service.dart';
import 'package:hisabe_mobile/features/budgets/data/budget_alert_service.dart';
import 'package:hisabe_mobile/features/budgets/data/budget_intelligence_service.dart';
import 'package:hisabe_mobile/features/budgets/domain/models/budget_intelligence.dart';

class MockNotificationService extends NotificationService {
  MockNotificationService() : super.forTesting();
  final List<Map<String, dynamic>> sentNotifications = [];

  @override
  Future<void> showInstantNotification({
    required int id,
    required String title,
    required String body,
    String channelId = NotificationService.channelReminders,
    String? payload,
  }) async {
    sentNotifications.add({
      'id': id,
      'title': title,
      'body': body,
      'channelId': channelId,
      'payload': payload,
    });
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late MockNotificationService mockNotifications;
  late BudgetIntelligenceService intelligenceService;
  late BudgetAlertService alertService;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    mockNotifications = MockNotificationService();
    intelligenceService = BudgetIntelligenceService(db: db);
    alertService = BudgetAlertService(
      db: db,
      notificationService: mockNotifications,
      userId: 'test_user_1',
      intelligenceService: intelligenceService,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Phase 5 - Budget Monitoring & Intelligence Calculations', () {
    test('1. Accurately calculates confirmed category spending and daily allowance', () async {
      final now = DateTime(2026, 11, 15); // Middle of November (30 days total)

      // Seed Food & Dining budget: Limit ETB 5,000
      await db.into(db.localBudgets).insert(
        LocalBudgetsCompanion(
          id: const Value('b_food'),
          userId: const Value('test_user_1'),
          categoryName: const Value('Food & Dining'),
          limitAmount: const Value(5000.0),
          spentAmount: const Value(0.0),
          period: const Value('monthly'),
          currency: const Value('ETB'),
          month: const Value(11),
          year: const Value(2026),
          syncStatus: const Value('synced'),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // Seed valid expense: ETB 1,500
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_food_1'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Food & Dining'),
          amount: const Value(1500.0),
          type: const Value('expense'),
          currency: const Value('ETB'),
          transactionDate: Value(DateTime(2026, 11, 5)),
          syncStatus: const Value('synced'),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // Seed second valid expense: ETB 500
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_food_2'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Food & Dining'),
          amount: const Value(500.0),
          type: const Value('expense'),
          currency: const Value('ETB'),
          transactionDate: Value(DateTime(2026, 11, 10)),
          syncStatus: const Value('synced'),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      final metrics = await intelligenceService.computeBudgetMetrics(11, 2026, now: now);

      expect(metrics.length, 1);
      final foodMetric = metrics.first;
      expect(foodMetric.spent, 2000.0);
      expect(foodMetric.limit, 5000.0);
      expect(foodMetric.remaining, 3000.0);
      expect(foodMetric.percentage, 0.4); // 40%
      expect(foodMetric.isExceeded, isFalse);

      // 30 - 15 + 1 = 16 days left in November
      expect(foodMetric.daysLeftInPeriod, 16);
      expect(foodMetric.dailyAllowance, closeTo(3000.0 / 16, 0.01));
    });

    test('2. Excludes internal transfers, deleted transactions, and different periods', () async {
      final now = DateTime(2026, 11, 15);

      await db.into(db.localBudgets).insert(
        LocalBudgetsCompanion(
          id: const Value('b_transport'),
          userId: const Value('test_user_1'),
          categoryName: const Value('Transport'),
          limitAmount: const Value(2000.0),
          month: const Value(11),
          year: const Value(2026),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // 1. Confirmed expense: ETB 400 (counted)
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_valid'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Transport'),
          amount: const Value(400.0),
          type: const Value('expense'),
          transactionDate: Value(DateTime(2026, 11, 8)),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // 2. Internal account transfer: ETB 1,000 (MUST BE EXCLUDED)
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_transfer'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          destinationAccountId: const Value('acc_2'),
          categoryName: const Value('Transport'),
          amount: const Value(1000.0),
          type: const Value('transfer'),
          transactionDate: Value(DateTime(2026, 11, 9)),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // 3. Soft-deleted expense: ETB 800 (MUST BE EXCLUDED)
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_deleted'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Transport'),
          amount: const Value(800.0),
          type: const Value('expense'),
          transactionDate: Value(DateTime(2026, 11, 10)),
          deletedAt: Value(DateTime(2026, 11, 11)),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // 4. Expense from a different month (October): ETB 300 (MUST BE EXCLUDED)
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_october'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Transport'),
          amount: const Value(300.0),
          type: const Value('expense'),
          transactionDate: Value(DateTime(2026, 10, 25)),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      final metrics = await intelligenceService.computeBudgetMetrics(11, 2026, now: now);

      expect(metrics.length, 1);
      final transport = metrics.first;
      expect(transport.spent, 400.0); // Only tx_valid counted!
      expect(transport.remaining, 1600.0);
    });

    test('3. Accurately calculates budget exceeded amounts and clamps percentage', () async {
      final now = DateTime(2026, 11, 20);

      await db.into(db.localBudgets).insert(
        LocalBudgetsCompanion(
          id: const Value('b_entertainment'),
          userId: const Value('test_user_1'),
          categoryName: const Value('Entertainment'),
          limitAmount: const Value(1000.0),
          month: const Value(11),
          year: const Value(2026),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // Overspend: ETB 1,450 spent on a 1,000 budget
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_overspend'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Entertainment'),
          amount: const Value(1450.0),
          type: const Value('expense'),
          transactionDate: Value(DateTime(2026, 11, 18)),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      final metrics = await intelligenceService.computeBudgetMetrics(11, 2026, now: now);
      final ent = metrics.first;

      expect(ent.spent, 1450.0);
      expect(ent.isExceeded, isTrue);
      expect(ent.exceeded, 450.0);
      expect(ent.remaining, 0.0);
      expect(ent.percentage, 1.45);
      expect(ent.dailyAllowance, 0.0); // Zero allowance when exceeded
    });
  });

  group('Phase 5 - Budget Alert Triggers & Deduplication', () {
    test('4. Fires each threshold alert once and prevents duplicate notifications', () async {
      final now = DateTime(2026, 11, 10);

      await db.into(db.localBudgets).insert(
        LocalBudgetsCompanion(
          id: const Value('b_shopping'),
          userId: const Value('test_user_1'),
          categoryName: const Value('Shopping'),
          limitAmount: const Value(2000.0),
          month: const Value(11),
          year: const Value(2026),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // Step A: Spend ETB 1,050 (52.5% of 2,000) -> Should trigger 50% threshold ONLY
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_shop_1'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Shopping'),
          amount: const Value(1050.0),
          type: const Value('expense'),
          transactionDate: Value(DateTime(2026, 11, 5)),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      final fired1 = await alertService.triggerCurrentPeriodCheck();
      expect(fired1, contains(50));
      expect(mockNotifications.sentNotifications.length, 1);
      expect(mockNotifications.sentNotifications.first['title'], contains('Shopping'));

      // Verify persisted row in localBudgetAlerts
      final alertsInDb = await (db.select(db.localBudgetAlerts)
            ..where((a) => a.budgetId.equals('b_shopping')))
          .get();
      expect(alertsInDb.length, 1);
      expect(alertsInDb.first.thresholdPct, 50);

      // Step B: Re-evaluating immediately with NO new spending -> MUST NOT DUPLICATE
      mockNotifications.sentNotifications.clear();
      final firedDuplicate = await alertService.triggerCurrentPeriodCheck();
      expect(firedDuplicate.isEmpty, isTrue);
      expect(mockNotifications.sentNotifications.isEmpty, isTrue);

      // Step C: Spend additional ETB 600 (Total ETB 1,650 = 82.5%) -> Should trigger 80% threshold ONLY
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_shop_2'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Shopping'),
          amount: const Value(600.0),
          type: const Value('expense'),
          transactionDate: Value(DateTime(2026, 11, 7)),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      final fired2 = await alertService.triggerCurrentPeriodCheck();
      expect(fired2, contains(80));
      expect(fired2, isNot(contains(50))); // 50 must NOT re-fire!
      expect(mockNotifications.sentNotifications.length, 1);

      // Step D: Spend additional ETB 400 (Total ETB 2,050 = 102.5% -> Exceeded)
      // Should trigger 90%, 100%, and 110 (Exceeded)
      mockNotifications.sentNotifications.clear();
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_shop_3'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Shopping'),
          amount: const Value(400.0),
          type: const Value('expense'),
          transactionDate: Value(DateTime(2026, 11, 9)),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      final fired3 = await alertService.triggerCurrentPeriodCheck();
      expect(fired3, containsAll([90, 100, 110]));
      expect(fired3, isNot(contains(50)));
      expect(fired3, isNot(contains(80)));
      expect(mockNotifications.sentNotifications.length, 3);
    });

    test('5. Persisted alerts survive app restart and prevent re-triggering', () async {
      final now = DateTime(2026, 11, 10);

      await db.into(db.localBudgets).insert(
        LocalBudgetsCompanion(
          id: const Value('b_restart_test'),
          userId: const Value('test_user_1'),
          categoryName: const Value('Utilities'),
          limitAmount: const Value(1000.0),
          month: const Value(11),
          year: const Value(2026),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_util_1'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Utilities'),
          amount: const Value(850.0), // 85% -> Triggers 50% and 80%
          type: const Value('expense'),
          transactionDate: Value(now),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // Run with first service instance
      await alertService.triggerCurrentPeriodCheck();
      expect(mockNotifications.sentNotifications.length, 2); // 50 and 80

      // Simulate App Restart: instantiate new service with same database
      mockNotifications.sentNotifications.clear();
      final freshMockNotifications = MockNotificationService();
      final newAlertService = BudgetAlertService(
        db: db,
        notificationService: freshMockNotifications,
        userId: 'test_user_1',
      );

      // Verify that after restart, no duplicate notifications fire
      final firedAfterRestart = await newAlertService.triggerCurrentPeriodCheck();
      expect(firedAfterRestart.isEmpty, isTrue);
      expect(freshMockNotifications.sentNotifications.isEmpty, isTrue);
    });

    test('6. Alert states correctly reset across new budget periods', () async {
      final novDate = DateTime(2026, 11, 15);
      final decDate = DateTime(2026, 12, 10);

      // Seed budget for November
      await db.into(db.localBudgets).insert(
        LocalBudgetsCompanion(
          id: const Value('b_groceries'),
          userId: const Value('test_user_1'),
          categoryName: const Value('Groceries'),
          limitAmount: const Value(3000.0),
          month: const Value(11),
          year: const Value(2026),
          createdAt: Value(novDate),
          updatedAt: Value(novDate),
        ),
      );

      // Spend in November -> ETB 1,600 (53%) -> 50% alert fires for November
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_groc_nov'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Groceries'),
          amount: const Value(1600.0),
          type: const Value('expense'),
          transactionDate: Value(novDate),
          createdAt: Value(novDate),
          updatedAt: Value(novDate),
        ),
      );

      await alertService.triggerCurrentPeriodCheck();
      expect(mockNotifications.sentNotifications.length, 1);

      // Now roll over to December:
      // Even though November's 50% alert fired, December has its own clean alert state!
      mockNotifications.sentNotifications.clear();

      final decMetrics = await intelligenceService.computeBudgetMetrics(12, 2026, now: decDate);
      expect(decMetrics.first.firedThresholds.contains(50), isFalse); // Reset for new period!

      // Spend in December -> ETB 1,800 -> 50% alert must fire for December!
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_groc_dec'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Groceries'),
          amount: const Value(1800.0),
          type: const Value('expense'),
          transactionDate: Value(decDate),
          createdAt: Value(decDate),
          updatedAt: Value(decDate),
        ),
      );

      final decMetricsUpdated = await intelligenceService.computeBudgetMetrics(12, 2026, now: decDate);
      final firedDec = await alertService.evaluateBudgetAlerts(
        settings: const BudgetAlertSettings(),
        metrics: decMetricsUpdated,
      );

      expect(firedDec, contains(50));
      expect(mockNotifications.sentNotifications.length, 1);
    });

    test('7. Respects user alert settings: global disable and individual thresholds', () async {
      final now = DateTime(2026, 11, 10);

      await db.into(db.localBudgets).insert(
        LocalBudgetsCompanion(
          id: const Value('b_dining'),
          userId: const Value('test_user_1'),
          categoryName: const Value('Dining'),
          limitAmount: const Value(1000.0),
          month: const Value(11),
          year: const Value(2026),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_din_1'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Dining'),
          amount: const Value(550.0), // 55%
          type: const Value('expense'),
          transactionDate: Value(now),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // Test A: Global Disabled -> Nothing fires
      final metrics = await intelligenceService.computeBudgetMetrics(11, 2026, now: now);
      final firedGlobalOff = await alertService.evaluateBudgetAlerts(
        settings: const BudgetAlertSettings(globalEnabled: false),
        metrics: metrics,
      );
      expect(firedGlobalOff.isEmpty, isTrue);
      expect(mockNotifications.sentNotifications.isEmpty, isTrue);

      // Test B: Threshold 50% Disabled -> Does not fire
      final fired50Off = await alertService.evaluateBudgetAlerts(
        settings: const BudgetAlertSettings(globalEnabled: true, threshold50: false),
        metrics: metrics,
      );
      expect(fired50Off.isEmpty, isTrue);
      expect(mockNotifications.sentNotifications.isEmpty, isTrue);
    });
  });

  group('Phase 5 - Financial Overview & Spending Insights', () {
    test('8. Calculates financial overview with savings rate, cash flow, and budget utilization', () async {
      final now = DateTime(2026, 11, 20);

      // Seed Income: ETB 20,000
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_inc_1'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Salary'),
          amount: const Value(20000.0),
          type: const Value('income'),
          transactionDate: Value(DateTime(2026, 11, 1)),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // Seed Expense: ETB 6,000
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_exp_1'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Rent'),
          amount: const Value(6000.0),
          type: const Value('expense'),
          transactionDate: Value(DateTime(2026, 11, 2)),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // Seed Budget: Limit ETB 10,000
      await db.into(db.localBudgets).insert(
        LocalBudgetsCompanion(
          id: const Value('b_rent'),
          userId: const Value('test_user_1'),
          categoryName: const Value('Rent'),
          limitAmount: const Value(10000.0),
          month: const Value(11),
          year: const Value(2026),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      final overview = await intelligenceService.computeFinancialOverview(11, 2026, now: now);

      expect(overview.totalIncome, 20000.0);
      expect(overview.totalExpenses, 6000.0);
      expect(overview.netCashFlow, 14000.0);
      expect(overview.savingsRate, 70.0); // 14,000 / 20,000 * 100 = 70%
      expect(overview.totalBudgetLimit, 10000.0);
      expect(overview.totalBudgetSpent, 6000.0);
      expect(overview.budgetUtilization, 60.0); // 6,000 / 10,000 * 100 = 60%
      expect(overview.averageDailySpending, closeTo(6000.0 / 20, 0.01)); // Day 20
    });

    test('9. Produces month-over-month comparison insights only when both periods have data', () async {
      final now = DateTime(2026, 11, 15);

      // Test A: No October data -> No comparison insights produced
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_nov_only'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Food'),
          amount: const Value(2500.0),
          type: const Value('expense'),
          transactionDate: Value(DateTime(2026, 11, 5)),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      final insightsBefore = await intelligenceService.computeSpendingInsights(11, 2026, now: now);
      // Contains top category and daily avg, but NO misleading percentage increase/decrease
      expect(insightsBefore.any((i) => i.type == InsightType.increase || i.type == InsightType.decrease), isFalse);

      // Test B: Seed October data (ETB 2,000) -> Now comparison is valid!
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_oct_data'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Food'),
          amount: const Value(2000.0),
          type: const Value('expense'),
          transactionDate: Value(DateTime(2026, 10, 15)),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      final insightsAfter = await intelligenceService.computeSpendingInsights(11, 2026, now: now);
      final increaseInsight = insightsAfter.firstWhere((i) => i.type == InsightType.increase);
      expect(increaseInsight.title, 'Spending Increased');
      // 2500 vs 2000 = +25%
      expect(increaseInsight.changePercent, 25.0);
    });
  });

  group('Phase 5 - Unusual Spending Detection (Rule-Based)', () {
    test('10. Requires at least 3 historical months before generating unusual spending warnings', () async {
      final novDate = DateTime(2026, 11, 15);

      // Only 1 historical month (October):
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_hist_oct'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Gadgets'),
          amount: const Value(500.0),
          type: const Value('expense'),
          transactionDate: Value(DateTime(2026, 10, 10)),
          createdAt: Value(novDate),
          updatedAt: Value(novDate),
        ),
      );

      // Current month has high spending (ETB 5,000 vs 500)
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_curr_nov'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Gadgets'),
          amount: const Value(5000.0),
          type: const Value('expense'),
          transactionDate: Value(DateTime(2026, 11, 10)),
          createdAt: Value(novDate),
          updatedAt: Value(novDate),
        ),
      );

      // Guard: Insufficient history (< 3 months) -> must return empty list!
      final warningsShortHistory = await intelligenceService.detectUnusualSpending(11, 2026);
      expect(warningsShortHistory.isEmpty, isTrue);

      // Now seed 2 additional prior months (August and September):
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_hist_aug'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Gadgets'),
          amount: const Value(600.0),
          type: const Value('expense'),
          transactionDate: Value(DateTime(2026, 8, 15)),
          createdAt: Value(novDate),
          updatedAt: Value(novDate),
        ),
      );
      await db.into(db.localTransactions).insert(
        LocalTransactionsCompanion(
          id: const Value('tx_hist_sep'),
          userId: const Value('test_user_1'),
          accountId: const Value('acc_1'),
          categoryName: const Value('Gadgets'),
          amount: const Value(700.0),
          type: const Value('expense'),
          transactionDate: Value(DateTime(2026, 9, 15)),
          createdAt: Value(novDate),
          updatedAt: Value(novDate),
        ),
      );

      // Now we have August, September, October (3 distinct historical months)!
      // 3-month average for Gadgets = (500 + 600 + 700) / 3 = 600 ETB
      // November spending = 5,000 ETB (+733% deviation > 200%) -> WarningLevel.high!
      final warnings = await intelligenceService.detectUnusualSpending(11, 2026);
      expect(warnings.length, 1);
      final warning = warnings.first;
      expect(warning.category, 'Gadgets');
      expect(warning.level, WarningLevel.high);
      expect(warning.amount, 5000.0);
      expect(warning.historicalAverage, 600.0);
      expect(warning.deviationPercent, closeTo(733.33, 0.1));
    });
  });
}
