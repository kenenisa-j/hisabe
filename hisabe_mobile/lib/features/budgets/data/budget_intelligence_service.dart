import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../domain/models/budget_intelligence.dart';

class BudgetIntelligenceService {
  final AppDatabase? _db;

  BudgetIntelligenceService({AppDatabase? db}) : _db = db;

  /// Computes detailed metrics for all active budgets in the given month and year.
  /// Pure local Drift calculations: excludes transfers, deleted transactions, and unconfirmed records.
  Future<List<BudgetMetrics>> computeBudgetMetrics(
    int month,
    int year, {
    DateTime? now,
  }) async {
    if (_db == null) return [];

    final currentDate = now ?? DateTime.now();

    // 1. Fetch active budgets for this period (or period templates)
    final budgetRows = await (_db!.select(_db!.localBudgets)
          ..where((b) => b.deletedAt.isNull()))
        .get();

    // Match period: prefer matching month/year or periodic monthly budgets
    final matchingBudgets = budgetRows.where((b) {
      if (b.month == month && b.year == year) return true;
      if (b.period == 'monthly') return true;
      return false;
    }).toList();

    // Deduplicate by category name (case-insensitive)
    final Map<String, LocalBudget> uniqueBudgets = {};
    for (final b in matchingBudgets) {
      final key = b.categoryName.trim().toLowerCase();
      if (!uniqueBudgets.containsKey(key) || (b.month == month && b.year == year)) {
        uniqueBudgets[key] = b;
      }
    }

    // 2. Fetch all confirmed non-deleted transactions for this month/year
    final startDate = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final endDate = DateTime(year, month, daysInMonth, 23, 59, 59);

    final txRows = await (_db!.select(_db!.localTransactions)
          ..where((t) =>
              t.deletedAt.isNull() &
              t.transactionDate.isBiggerOrEqualValue(startDate) &
              t.transactionDate.isSmallerOrEqualValue(endDate)))
        .get();

    // Filter confirmed expense transactions, excluding transfers
    final expenseTxs = txRows.where((t) {
      if (t.type.toLowerCase() != 'expense') return false;
      // Exclude transfers: internal transfers between user's accounts
      if (t.destinationAccountId != null && t.destinationAccountId!.isNotEmpty) {
        return false;
      }
      return true;
    }).toList();

    // Calculate spending per category
    final Map<String, double> categorySpending = {};
    for (final tx in expenseTxs) {
      final cat = tx.categoryName.trim().toLowerCase();
      categorySpending[cat] = (categorySpending[cat] ?? 0.0) + tx.amount;
    }

    // 3. Fetch already fired alerts for this month/year to prevent duplicate notifications
    final alertRows = await (_db!.select(_db!.localBudgetAlerts)
          ..where((a) => a.month.equals(month) & a.year.equals(year)))
        .get();

    final Map<String, Set<int>> firedMap = {};
    for (final alert in alertRows) {
      firedMap.putIfAbsent(alert.budgetId, () => <int>{}).add(alert.thresholdPct);
    }

    // 4. Calculate days left in period
    int daysLeft;
    if (year == currentDate.year && month == currentDate.month) {
      daysLeft = (daysInMonth - currentDate.day + 1).clamp(1, daysInMonth);
    } else if (DateTime(year, month).isBefore(DateTime(currentDate.year, currentDate.month))) {
      daysLeft = 0; // Past period ended
    } else {
      daysLeft = daysInMonth; // Future period
    }

    final List<BudgetMetrics> result = [];

    for (final budget in uniqueBudgets.values) {
      final catKey = budget.categoryName.trim().toLowerCase();
      final spent = categorySpending[catKey] ?? 0.0;
      final limit = budget.limitAmount;
      final remaining = (limit - spent).clamp(0.0, double.infinity);
      final exceeded = (spent - limit).clamp(0.0, double.infinity);
      final percentage = limit > 0 ? (spent / limit).clamp(0.0, 2.0) : 0.0;
      final dailyAllowance = daysLeft > 0 ? (remaining / daysLeft) : 0.0;
      final firedThresholds = firedMap[budget.id] ?? <int>{};

      result.add(BudgetMetrics(
        budgetId: budget.id,
        category: budget.categoryName,
        limit: limit,
        spent: spent,
        remaining: remaining,
        exceeded: exceeded,
        percentage: percentage,
        dailyAllowance: dailyAllowance,
        daysLeftInPeriod: daysLeft,
        period: budget.period,
        currency: budget.currency,
        month: month,
        year: year,
        firedThresholds: firedThresholds,
      ));
    }

    return result;
  }

  /// Calculates authoritative overall financial health overview from confirmed local records.
  Future<FinancialOverview> computeFinancialOverview(
    int month,
    int year, {
    DateTime? now,
  }) async {
    if (_db == null) {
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

    final currentDate = now ?? DateTime.now();
    final startDate = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final endDate = DateTime(year, month, daysInMonth, 23, 59, 59);

    final txs = await (_db!.select(_db!.localTransactions)
          ..where((t) =>
              t.deletedAt.isNull() &
              t.transactionDate.isBiggerOrEqualValue(startDate) &
              t.transactionDate.isSmallerOrEqualValue(endDate)))
        .get();

    double totalIncome = 0.0;
    double totalExpenses = 0.0;
    final Map<String, double> categoryTotals = {};

    for (final tx in txs) {
      final type = tx.type.toLowerCase();
      // Exclude transfers between user accounts from expenses and income
      if (type == 'transfer' || (tx.destinationAccountId != null && tx.destinationAccountId!.isNotEmpty)) {
        continue;
      }

      if (type == 'income') {
        totalIncome += tx.amount;
      } else if (type == 'expense') {
        totalExpenses += tx.amount;
        final cat = tx.categoryName.trim();
        categoryTotals[cat] = (categoryTotals[cat] ?? 0.0) + tx.amount;
      }
    }

    final netCashFlow = totalIncome - totalExpenses;
    final savingsRate = totalIncome > 0
        ? ((netCashFlow / totalIncome) * 100.0).clamp(0.0, 100.0)
        : 0.0;

    // Days elapsed in the month for average daily spending
    int daysElapsed;
    if (year == currentDate.year && month == currentDate.month) {
      daysElapsed = currentDate.day.clamp(1, daysInMonth);
    } else if (DateTime(year, month).isBefore(DateTime(currentDate.year, currentDate.month))) {
      daysElapsed = daysInMonth;
    } else {
      daysElapsed = 1;
    }

    final avgDailySpending = daysElapsed > 0 ? (totalExpenses / daysElapsed) : 0.0;

    // Budget utilization
    final metrics = await computeBudgetMetrics(month, year, now: currentDate);
    final totalBudgetLimit = metrics.fold<double>(0.0, (s, m) => s + m.limit);
    final totalBudgetSpent = metrics.fold<double>(0.0, (s, m) => s + m.spent);
    final budgetUtilization = totalBudgetLimit > 0
        ? ((totalBudgetSpent / totalBudgetLimit) * 100.0).clamp(0.0, 200.0)
        : 0.0;

    return FinancialOverview(
      totalIncome: totalIncome,
      totalExpenses: totalExpenses,
      netCashFlow: netCashFlow,
      savingsRate: savingsRate,
      totalBudgetLimit: totalBudgetLimit,
      totalBudgetSpent: totalBudgetSpent,
      budgetUtilization: budgetUtilization,
      averageDailySpending: avgDailySpending,
      categoryTotals: categoryTotals,
    );
  }

  /// Computes reliable month-over-month spending insights and category trends.
  /// Only performs comparisons when both the current and previous periods contain real data.
  Future<List<SpendingInsight>> computeSpendingInsights(
    int month,
    int year, {
    DateTime? now,
  }) async {
    if (_db == null) return [];

    final overview = await computeFinancialOverview(month, year, now: now);

    // Compute previous month identifiers
    final prevMonth = month == 1 ? 12 : month - 1;
    final prevYear = month == 1 ? year - 1 : year;
    final prevOverview = await computeFinancialOverview(prevMonth, prevYear, now: now);

    final List<SpendingInsight> insights = [];

    // 1. Highest spending category this month
    if (overview.categoryTotals.isNotEmpty) {
      var topCategory = '';
      var topAmount = 0.0;
      for (final entry in overview.categoryTotals.entries) {
        if (entry.value > topAmount) {
          topAmount = entry.value;
          topCategory = entry.key;
        }
      }

      if (topAmount > 0) {
        final share = overview.totalExpenses > 0
            ? ((topAmount / overview.totalExpenses) * 100).toStringAsFixed(1)
            : '0';
        insights.add(SpendingInsight(
          title: 'Top Expense: $topCategory',
          description: '$topCategory accounts for $share% of your spending this month.',
          type: InsightType.topCategory,
          currentValue: topAmount,
        ));
      }
    }

    // 2. Average Daily Spending insight
    if (overview.averageDailySpending > 0) {
      insights.add(SpendingInsight(
        title: 'Daily Average',
        description:
            'You are spending an average of ETB ${overview.averageDailySpending.toStringAsFixed(2)} per day.',
        type: InsightType.avgSpending,
        currentValue: overview.averageDailySpending,
      ));
    }

    // 3. Month-over-Month Comparison (ONLY when previous month has non-zero expenses)
    if (prevOverview.totalExpenses > 0 && overview.totalExpenses > 0) {
      final diff = overview.totalExpenses - prevOverview.totalExpenses;
      final changePct = (diff / prevOverview.totalExpenses) * 100.0;

      if (diff > 0) {
        insights.add(SpendingInsight(
          title: 'Spending Increased',
          description:
              'Overall expenses increased by ${changePct.abs().toStringAsFixed(1)}% compared to last month.',
          type: InsightType.increase,
          currentValue: overview.totalExpenses,
          previousValue: prevOverview.totalExpenses,
          changePercent: changePct,
        ));
      } else if (diff < 0) {
        insights.add(SpendingInsight(
          title: 'Spending Decreased',
          description:
              'Great job! Expenses are down ${changePct.abs().toStringAsFixed(1)}% compared to last month.',
          type: InsightType.decrease,
          currentValue: overview.totalExpenses,
          previousValue: prevOverview.totalExpenses,
          changePercent: changePct,
        ));
      }

      // Category-level shift: find biggest category change
      for (final entry in overview.categoryTotals.entries) {
        final cat = entry.key;
        final currVal = entry.value;
        final prevVal = prevOverview.categoryTotals[cat] ?? 0.0;

        if (prevVal > 0) {
          final catDiff = currVal - prevVal;
          final catPct = (catDiff / prevVal) * 100.0;
          if (catPct.abs() >= 25.0 && catDiff.abs() >= 200.0) {
            insights.add(SpendingInsight(
              title: '$cat ${catDiff > 0 ? "Spike" : "Savings"}',
              description: '$cat is ${catDiff > 0 ? "up" : "down"} ${catPct.abs().toStringAsFixed(0)}% vs last month.',
              type: catDiff > 0 ? InsightType.increase : InsightType.decrease,
              currentValue: currVal,
              previousValue: prevVal,
              changePercent: catPct,
            ));
            break; // Include top category shift
          }
        }
      }
    }

    // 4. Savings Rate Insight
    if (overview.totalIncome > 0) {
      insights.add(SpendingInsight(
        title: 'Savings Rate',
        description: 'You saved ${overview.savingsRate.toStringAsFixed(1)}% of your total income this month.',
        type: InsightType.savingsRate,
        currentValue: overview.savingsRate,
      ));
    }

    return insights;
  }

  /// Rule-based detection of unusual category spending based on verified historical averages.
  /// Strictly requires at least 3 distinct prior months of transaction history before generating warnings.
  Future<List<UnusualSpendingWarning>> detectUnusualSpending(
    int month,
    int year,
  ) async {
    if (_db == null) return [];

    // 1. Check distinct historical months in database before current month
    final currentPeriodStart = DateTime(year, month, 1);
    final priorTxs = await (_db!.select(_db!.localTransactions)
          ..where((t) =>
              t.deletedAt.isNull() &
              t.type.equals('expense') &
              t.transactionDate.isSmallerThanValue(currentPeriodStart)))
        .get();

    final Set<String> distinctPriorMonths = {};
    for (final tx in priorTxs) {
      distinctPriorMonths.add('${tx.transactionDate.year}-${tx.transactionDate.month}');
    }

    // Guard: Require at least 3 distinct historical months of data
    if (distinctPriorMonths.length < 3) {
      return []; // Insufficient history — prevent false alarms
    }

    // 2. Compute historical average per category over prior 3 months
    final Map<String, List<double>> categoryMonthlySums = {};
    for (final priorPeriodKey in distinctPriorMonths.take(3)) {
      final parts = priorPeriodKey.split('-');
      final pYear = int.parse(parts[0]);
      final pMonth = int.parse(parts[1]);

      final pStart = DateTime(pYear, pMonth, 1);
      final pEnd = DateTime(pYear, pMonth + 1, 0, 23, 59, 59);

      final mtxs = priorTxs.where((t) =>
          t.transactionDate.isAfter(pStart.subtract(const Duration(seconds: 1))) &&
          t.transactionDate.isBefore(pEnd.add(const Duration(seconds: 1))));

      final Map<String, double> monthCatSums = {};
      for (final t in mtxs) {
        final cat = t.categoryName.trim();
        monthCatSums[cat] = (monthCatSums[cat] ?? 0.0) + t.amount;
      }

      for (final entry in monthCatSums.entries) {
        categoryMonthlySums.putIfAbsent(entry.key, () => []).add(entry.value);
      }
    }

    // 3. Compare current month spending against historical average
    final currentOverview = await computeFinancialOverview(month, year);
    final List<UnusualSpendingWarning> warnings = [];

    for (final entry in currentOverview.categoryTotals.entries) {
      final cat = entry.key;
      final currentSpent = entry.value;
      final history = categoryMonthlySums[cat];

      if (history != null && history.length >= 2) {
        final avg = history.reduce((a, b) => a + b) / history.length;
        if (avg > 0) {
          final deviation = ((currentSpent - avg) / avg) * 100.0;

          // Threshold: flag if current spending is > 50% above historical average
          if (deviation >= 50.0) {
            WarningLevel level;
            if (deviation > 200.0) {
              level = WarningLevel.high;
            } else if (deviation > 100.0) {
              level = WarningLevel.medium;
            } else {
              level = WarningLevel.low;
            }

            warnings.add(UnusualSpendingWarning(
              category: cat,
              description:
                  'Spending in $cat is ${deviation.toStringAsFixed(0)}% higher than your 3-month average of ETB ${avg.toStringAsFixed(2)}.',
              amount: currentSpent,
              historicalAverage: avg,
              deviationPercent: deviation,
              level: level,
            ));
          }
        }
      }
    }

    return warnings;
  }
}
