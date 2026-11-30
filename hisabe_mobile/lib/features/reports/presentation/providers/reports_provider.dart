import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/reports_repository.dart';
import '../../domain/models/financial_report.dart';

enum ReportPeriodPreset {
  thisMonth('this_month', 'This Month'),
  lastMonth('last_month', 'Last Month'),
  thisYear('this_year', 'This Year'),
  allTime('all_time', 'All Time'),
  custom('custom', 'Custom Range');

  final String value;
  final String label;
  const ReportPeriodPreset(this.value, this.label);
}

class ReportFilterState {
  final ReportPeriodPreset preset;
  final DateTimeRange? customRange;

  const ReportFilterState({
    this.preset = ReportPeriodPreset.thisMonth,
    this.customRange,
  });

  ReportFilterState copyWith({
    ReportPeriodPreset? preset,
    DateTimeRange? customRange,
  }) {
    return ReportFilterState(
      preset: preset ?? this.preset,
      customRange: customRange ?? this.customRange,
    );
  }
}

final reportFilterProvider = StateProvider<ReportFilterState>(
  (ref) => const ReportFilterState(),
);

final financialReportProvider = FutureProvider.autoDispose<FinancialReport>((
  ref,
) async {
  final repository = ref.watch(reportsRepositoryProvider);
  final filter = ref.watch(reportFilterProvider);

  String? startDate;
  String? endDate;

  if (filter.preset == ReportPeriodPreset.custom &&
      filter.customRange != null) {
    startDate = filter.customRange!.start.toIso8601String();
    endDate = filter.customRange!.end.toIso8601String();
  }

  try {
    return await repository.getFinancialReport(
      period: filter.preset.value,
      startDate: startDate,
      endDate: endDate,
    );
  } catch (_) {
    return const FinancialReport(
      totalIncome: 0.0,
      totalExpense: 0.0,
      netSavings: 0.0,
      categoryBreakdown: [],
    );
  }
});
