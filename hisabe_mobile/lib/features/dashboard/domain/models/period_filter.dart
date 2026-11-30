enum PeriodFilter {
  today('today', 'Today'),
  thisMonth('this_month', 'This Month'),
  lastMonth('last_month', 'Last Month'),
  thisYear('this_year', 'This Year'),
  allTime('all_time', 'All Time');

  final String value;
  final String label;

  const PeriodFilter(this.value, this.label);
}

class FinancialSummary {
  final double totalBalance;
  final double totalIncome;
  final double totalExpense;
  final double totalSavings;
  final double? incomeChangePercent;
  final double? expenseChangePercent;
  final PeriodFilter period;

  const FinancialSummary({
    required this.totalBalance,
    required this.totalIncome,
    required this.totalExpense,
    required this.totalSavings,
    this.incomeChangePercent,
    this.expenseChangePercent,
    required this.period,
  });

  factory FinancialSummary.fromJson(
    Map<String, dynamic> rawJson,
    PeriodFilter period,
  ) {
    final json = (rawJson['metrics'] as Map<String, dynamic>?) ??
        (rawJson['data'] as Map<String, dynamic>?) ??
        rawJson;
    return FinancialSummary(
      totalBalance: (json['totalBalance'] as num?)?.toDouble() ??
          (json['totalBalanceEtb'] as num?)?.toDouble() ??
          0.0,
      totalIncome: (json['totalIncome'] as num?)?.toDouble() ??
          (json['monthlyIncomeEtb'] as num?)?.toDouble() ??
          0.0,
      totalExpense: (json['totalExpense'] as num?)?.toDouble() ??
          (json['monthlyExpenseEtb'] as num?)?.toDouble() ??
          0.0,
      totalSavings: (json['totalSavings'] as num?)?.toDouble() ??
          (json['netSavingsEtb'] as num?)?.toDouble() ??
          0.0,
      incomeChangePercent: (json['incomeChangePercent'] as num?)?.toDouble(),
      expenseChangePercent: (json['expenseChangePercent'] as num?)?.toDouble(),
      period: period,
    );
  }
}
