import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../accounts/data/account_repository.dart';
import '../../../accounts/domain/models/account.dart';
import '../../../transactions/data/transaction_repository.dart';
import '../../../transactions/domain/models/transaction.dart';
import '../../domain/models/period_filter.dart';

/// Indicates if the dashboard is operating in offline mode
final isOfflineModeProvider = StateProvider<bool>((ref) => false);

/// Currently selected financial period state
final selectedPeriodProvider = StateProvider<PeriodFilter>((ref) {
  return PeriodFilter.thisMonth;
});

/// Fetches financial summaries from the API. On network failure or offline,
/// calculates authoritative totals from local Drift database records.
final financialSummaryProvider = FutureProvider<FinancialSummary>((ref) async {
  final period = ref.watch(selectedPeriodProvider);
  final repository = ref.watch(accountRepositoryProvider);

  try {
    final response = await repository.getFinancialSummaryForPeriod(period.value);
    final summary = FinancialSummary.fromJson(response, period);
    ref.read(isOfflineModeProvider.notifier).state = false;
    return summary;
  } catch (e) {
    ref.read(isOfflineModeProvider.notifier).state = true;
    final localMap = await repository.calculateLocalFinancialSummary(period.value);
    return FinancialSummary.fromJson(localMap, period);
  }
});

/// Provider for user account balances — queried from local repository
final userAccountsProvider = FutureProvider<List<Account>>((ref) async {
  final repository = ref.watch(accountRepositoryProvider);
  try {
    return await repository.getAccounts();
  } catch (_) {
    return [];
  }
});

/// Provider for recent user transactions — queried from local repository
final recentTransactionsProvider =
    FutureProvider<List<TransactionModel>>((ref) async {
  final repository = ref.watch(transactionRepositoryProvider);
  try {
    return await repository.getRecentTransactions(limit: 5);
  } catch (e) {
    ref.read(isOfflineModeProvider.notifier).state = true;
    return [];
  }
});

/// Daily Financial Summary (Today's authoritative local Drift income, expense & net)
final dailyFinancialSummaryProvider =
    FutureProvider<FinancialSummary>((ref) async {
  final repository = ref.watch(accountRepositoryProvider);
  try {
    final localMap = await repository.calculateLocalFinancialSummary('today');
    return FinancialSummary.fromJson(localMap, PeriodFilter.today);
  } catch (_) {
    return const FinancialSummary(
      totalBalance: 0.0,
      totalIncome: 0.0,
      totalExpense: 0.0,
      totalSavings: 0.0,
      period: PeriodFilter.today,
    );
  }
});

/// Net flow and balance breakdown for each registered bank / wallet
final accountsNetFlowProvider =
    FutureProvider<List<AccountNetFlow>>((ref) async {
  final repository = ref.watch(accountRepositoryProvider);
  try {
    return await repository.getAccountsNetFlow();
  } catch (_) {
    return [];
  }
});
