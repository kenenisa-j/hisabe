import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/transaction_repository.dart';
import '../../domain/models/transaction.dart';
import '../../domain/models/transaction_filter.dart';

/// Active filter state provider
final transactionFilterProvider = StateProvider<TransactionFilter>((ref) {
  return const TransactionFilter();
});

/// Filtered transactions provider querying the backend with parameters
final filteredTransactionsProvider =
    FutureProvider.autoDispose<List<TransactionModel>>((ref) async {
      final repository = ref.watch(transactionRepositoryProvider);
      final filter = ref.watch(transactionFilterProvider);

      try {
        return await repository.getTransactions(
          type: filter.type,
          accountId: filter.accountId,
          category: filter.category,
          startDate: filter.startDate?.toIso8601String(),
          endDate: filter.endDate?.toIso8601String(),
        );
      } catch (_) {
        return [];
      }
    });

/// Provider for a single transaction detail by id
final transactionDetailProvider =
    FutureProvider.family<TransactionModel?, String>((ref, id) async {
  final repository = ref.watch(transactionRepositoryProvider);
  return repository.getTransactionById(id);
});
