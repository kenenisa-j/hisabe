class CategorySpending {
  final String category;
  final double amount;
  final double percentage;

  const CategorySpending({
    required this.category,
    required this.amount,
    required this.percentage,
  });

  factory CategorySpending.fromJson(Map<String, dynamic> json) {
    return CategorySpending(
      category: json['category'] ?? json['name'] ?? 'General',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class CashFlowTrend {
  final String label;
  final double income;
  final double expense;

  const CashFlowTrend({
    required this.label,
    required this.income,
    required this.expense,
  });

  double get net => income - expense;

  factory CashFlowTrend.fromJson(Map<String, dynamic> json) {
    return CashFlowTrend(
      label: json['label'] ?? json['date'] ?? 'Period',
      income: (json['income'] as num?)?.toDouble() ?? 0.0,
      expense: (json['expense'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class BalanceTrendPoint {
  final String label;
  final double netWorth;
  final double cumulativeSavings;

  const BalanceTrendPoint({
    required this.label,
    required this.netWorth,
    required this.cumulativeSavings,
  });

  factory BalanceTrendPoint.fromJson(Map<String, dynamic> json) {
    return BalanceTrendPoint(
      label: json['label'] ?? json['date'] ?? 'Period',
      netWorth: (json['netWorth'] as num?)?.toDouble() ??
          (json['net_worth'] as num?)?.toDouble() ??
          0.0,
      cumulativeSavings: (json['cumulativeSavings'] as num?)?.toDouble() ??
          (json['cumulative_savings'] as num?)?.toDouble() ??
          (json['savings'] as num?)?.toDouble() ??
          0.0,
    );
  }
}

class FinancialReport {
  final double totalIncome;
  final double totalExpense;
  final double netSavings;
  final String currency;
  final List<CategorySpending> categoryBreakdown;
  final List<CashFlowTrend> trends;
  final List<BalanceTrendPoint> balanceTrends;

  const FinancialReport({
    required this.totalIncome,
    required this.totalExpense,
    required this.netSavings,
    this.currency = 'ETB',
    required this.categoryBreakdown,
    this.trends = const [],
    this.balanceTrends = const [],
  });

  factory FinancialReport.fromJson(Map<String, dynamic> json) {
    final rawBreakdown =
        json['categoryBreakdown'] as List? ?? json['categories'] as List? ?? [];
    final breakdown = rawBreakdown
        .map((item) => CategorySpending.fromJson(item as Map<String, dynamic>))
        .toList();

    final rawTrends =
        json['trends'] as List? ?? json['cashFlowTrends'] as List? ?? [];
    final trendsList = rawTrends
        .map((item) => CashFlowTrend.fromJson(item as Map<String, dynamic>))
        .toList();

    final rawBalanceTrends =
        json['balanceTrends'] as List? ?? json['savingsTrends'] as List? ?? [];
    final balanceTrendsList = rawBalanceTrends
        .map((item) => BalanceTrendPoint.fromJson(item as Map<String, dynamic>))
        .toList();

    return FinancialReport(
      totalIncome: (json['totalIncome'] as num?)?.toDouble() ??
          (json['total_income'] as num?)?.toDouble() ??
          0.0,
      totalExpense: (json['totalExpense'] as num?)?.toDouble() ??
          (json['total_expense'] as num?)?.toDouble() ??
          0.0,
      netSavings: (json['netSavings'] as num?)?.toDouble() ??
          (json['net_savings'] as num?)?.toDouble() ??
          0.0,
      currency: json['currency'] ?? 'ETB',
      categoryBreakdown: breakdown,
      trends: trendsList,
      balanceTrends: balanceTrendsList,
    );
  }
}
