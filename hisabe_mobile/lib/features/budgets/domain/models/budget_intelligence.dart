/// Domain models for Phase 5: Budget Intelligence & Financial Alerts

/// Extended budget metrics for a single budget category
class BudgetMetrics {
  final String budgetId;
  final String category;
  final double limit;
  final double spent; // confirmed expense transactions only, excl. transfers
  final double remaining; // limit - spent, clamped >= 0
  final double exceeded; // spent - limit, clamped >= 0 (0 if not exceeded)
  final double percentage; // spent / limit, clamped 0.0 .. 2.0
  final double dailyAllowance; // remaining / daysLeftInPeriod, 0 if period ended
  final int daysLeftInPeriod;
  final String period;
  final String currency;
  final int month;
  final int year;
  final Set<int> firedThresholds; // e.g. {50, 80, 90, 100, 110}

  const BudgetMetrics({
    required this.budgetId,
    required this.category,
    required this.limit,
    required this.spent,
    required this.remaining,
    required this.exceeded,
    required this.percentage,
    required this.dailyAllowance,
    required this.daysLeftInPeriod,
    required this.period,
    required this.currency,
    required this.month,
    required this.year,
    required this.firedThresholds,
  });

  bool get isExceeded => exceeded > 0;
  bool get isNearLimit => percentage >= 0.8 && !isExceeded;

  BudgetMetrics copyWith({
    String? budgetId,
    String? category,
    double? limit,
    double? spent,
    double? remaining,
    double? exceeded,
    double? percentage,
    double? dailyAllowance,
    int? daysLeftInPeriod,
    String? period,
    String? currency,
    int? month,
    int? year,
    Set<int>? firedThresholds,
  }) {
    return BudgetMetrics(
      budgetId: budgetId ?? this.budgetId,
      category: category ?? this.category,
      limit: limit ?? this.limit,
      spent: spent ?? this.spent,
      remaining: remaining ?? this.remaining,
      exceeded: exceeded ?? this.exceeded,
      percentage: percentage ?? this.percentage,
      dailyAllowance: dailyAllowance ?? this.dailyAllowance,
      daysLeftInPeriod: daysLeftInPeriod ?? this.daysLeftInPeriod,
      period: period ?? this.period,
      currency: currency ?? this.currency,
      month: month ?? this.month,
      year: year ?? this.year,
      firedThresholds: firedThresholds ?? this.firedThresholds,
    );
  }
}

/// User-configurable alert preferences per budget or globally
class BudgetAlertSettings {
  final bool globalEnabled;
  final bool threshold50;
  final bool threshold80;
  final bool threshold90;
  final bool threshold100;
  final bool thresholdExceeded; // > 100% (110)

  const BudgetAlertSettings({
    this.globalEnabled = true,
    this.threshold50 = true,
    this.threshold80 = true,
    this.threshold90 = true,
    this.threshold100 = true,
    this.thresholdExceeded = true,
  });

  bool isThresholdEnabled(int thresholdPct) {
    if (!globalEnabled) return false;
    switch (thresholdPct) {
      case 50:
        return threshold50;
      case 80:
        return threshold80;
      case 90:
        return threshold90;
      case 100:
        return threshold100;
      case 110:
        return thresholdExceeded;
      default:
        return false;
    }
  }

  BudgetAlertSettings copyWith({
    bool? globalEnabled,
    bool? threshold50,
    bool? threshold80,
    bool? threshold90,
    bool? threshold100,
    bool? thresholdExceeded,
  }) {
    return BudgetAlertSettings(
      globalEnabled: globalEnabled ?? this.globalEnabled,
      threshold50: threshold50 ?? this.threshold50,
      threshold80: threshold80 ?? this.threshold80,
      threshold90: threshold90 ?? this.threshold90,
      threshold100: threshold100 ?? this.threshold100,
      thresholdExceeded: thresholdExceeded ?? this.thresholdExceeded,
    );
  }
}

enum InsightType { increase, decrease, topCategory, avgSpending, savingsRate }

/// A single spending insight (category comparison or spending trend)
class SpendingInsight {
  final String title;
  final String description;
  final InsightType type;
  final double? currentValue;
  final double? previousValue;
  final double? changePercent; // positive = increase, negative = decrease

  const SpendingInsight({
    required this.title,
    required this.description,
    required this.type,
    this.currentValue,
    this.previousValue,
    this.changePercent,
  });
}

enum WarningLevel { low, medium, high }

/// An unusual spending warning (explainable rule-based detection, no fake AI)
class UnusualSpendingWarning {
  final String category;
  final String description;
  final double amount;
  final double historicalAverage;
  final double deviationPercent;
  final WarningLevel level;

  const UnusualSpendingWarning({
    required this.category,
    required this.description,
    required this.amount,
    required this.historicalAverage,
    required this.deviationPercent,
    required this.level,
  });
}

/// Overall financial overview for the active month or period
class FinancialOverview {
  final double totalIncome;
  final double totalExpenses; // confirmed expense transactions only, excl. transfers
  final double netCashFlow; // income - expenses
  final double savingsRate; // (netCashFlow / totalIncome * 100).clamp(0, 100)
  final double totalBudgetLimit;
  final double totalBudgetSpent;
  final double budgetUtilization; // (totalBudgetSpent / totalBudgetLimit * 100)
  final double averageDailySpending; // totalExpenses / daysElapsed
  final Map<String, double> categoryTotals; // category -> total spent this period

  const FinancialOverview({
    required this.totalIncome,
    required this.totalExpenses,
    required this.netCashFlow,
    required this.savingsRate,
    required this.totalBudgetLimit,
    required this.totalBudgetSpent,
    required this.budgetUtilization,
    required this.averageDailySpending,
    required this.categoryTotals,
  });
}
