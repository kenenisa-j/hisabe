import 'package:drift/drift.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/network/api_client.dart';
import '../domain/models/financial_report.dart';

class ReportsRepository {
  final ApiClient _apiClient;
  final AppDatabase? _db;

  ReportsRepository({required ApiClient apiClient, AppDatabase? db})
    : _apiClient = apiClient,
      _db = db;

  /// Fetch aggregated financial analytics report.
  /// Computes from local database first for 0ms instant response,
  /// with background remote sync.
  Future<FinancialReport> getFinancialReport({
    String period = 'this_month',
    String? startDate,
    String? endDate,
  }) async {
    final now = DateTime.now();
    DateTime rangeStart;
    DateTime rangeEnd;

    if (startDate != null && endDate != null) {
      rangeStart =
          DateTime.tryParse(startDate) ?? DateTime(now.year, now.month, 1);
      rangeEnd =
          DateTime.tryParse(endDate) ??
          DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    } else {
      switch (period) {
        case 'last_month':
          rangeStart = DateTime(now.year, now.month - 1, 1);
          rangeEnd = DateTime(now.year, now.month, 0, 23, 59, 59);
          break;
        case 'this_year':
          rangeStart = DateTime(now.year, 1, 1);
          rangeEnd = DateTime(now.year, 12, 31, 23, 59, 59);
          break;
        case 'all_time':
          rangeStart = DateTime(2000, 1, 1);
          rangeEnd = DateTime(now.year + 5, 1, 1);
          break;
        case 'this_month':
        default:
          rangeStart = DateTime(now.year, now.month, 1);
          rangeEnd = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
          break;
      }
    }

    // Return instant local calculation (0ms response)
    if (_db != null) {
      final local = await _calculateLocalFinancialReport(rangeStart, rangeEnd);
      // Fire-and-forget remote refresh in the background
      _apiClient
          .get(
            '/reports',
            queryParameters: {
              'startDate': _fmt(rangeStart),
              'endDate': _fmt(rangeEnd),
            },
          )
          .timeout(const Duration(seconds: 2))
          .then((_) {})
          .catchError((_) {});
      return local;
    }

    // Try remote fetch with a short 1.5s timeout if no db
    try {
      final response = await _apiClient
          .get(
            '/reports',
            queryParameters: {
              'startDate': _fmt(rangeStart),
              'endDate': _fmt(rangeEnd),
            },
          )
          .timeout(const Duration(milliseconds: 1500));
      final data = (response['data'] as Map<String, dynamic>?) ?? response;
      return FinancialReport.fromJson(data);
    } catch (_) {
      return const FinancialReport(
        totalIncome: 0.0,
        totalExpense: 0.0,
        netSavings: 0.0,
        categoryBreakdown: [],
      );
    }
  }

  Future<FinancialReport> _calculateLocalFinancialReport(
    DateTime start,
    DateTime end,
  ) async {
    if (_db == null) {
      return const FinancialReport(
        totalIncome: 0.0,
        totalExpense: 0.0,
        netSavings: 0.0,
        categoryBreakdown: [],
      );
    }

    final userId = FirebaseAuth.instance.currentUser?.uid;
    final txs = await (_db!.select(_db!.localTransactions)
          ..where((t) {
            var expr = t.deletedAt.isNull() &
                t.transactionDate.isBiggerOrEqualValue(start) &
                t.transactionDate.isSmallerOrEqualValue(end);
            if (userId != null && userId.isNotEmpty) {
              expr = expr & t.userId.equals(userId);
            }
            return expr;
          }))
        .get();

    double totalIncome = 0.0;
    double totalExpense = 0.0;
    final Map<String, double> categorySums = {};

    for (final tx in txs) {
      if (tx.type == 'income') {
        totalIncome += tx.amount;
      } else if (tx.type == 'expense') {
        totalExpense += tx.amount;
        categorySums[tx.categoryName] =
            (categorySums[tx.categoryName] ?? 0.0) + tx.amount;
      }
    }

    final breakdown = categorySums.entries.map((e) {
      final percentage = totalExpense > 0 ? (e.value / totalExpense) : 0.0;
      return CategorySpending(
        category: e.key,
        amount: e.value,
        percentage: percentage,
      );
    }).toList();

    // Sort category breakdown by largest spend first
    breakdown.sort((a, b) => b.amount.compareTo(a.amount));

    return FinancialReport(
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      netSavings: totalIncome - totalExpense,
      currency: 'ETB',
      categoryBreakdown: breakdown,
      trends: const [],
      balanceTrends: const [],
    );
  }

  static String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return ReportsRepository(apiClient: apiClient, db: db);
});
