import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/budgets/presentation/providers/budget_provider.dart';
import '../../features/dashboard/presentation/providers/dashboard_provider.dart';
import '../../features/debts/data/debt_repository.dart';
import '../../features/goals/data/savings_repository.dart';
import '../../features/transactions/presentation/providers/transaction_provider.dart';
import '../database/database_provider.dart';
import '../network/api_client.dart';
import '../storage/token_storage.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import 'sync_engine.dart';

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final db = ref.watch(appDatabaseProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);
  return SyncEngine(
    apiClient: apiClient,
    db: db,
    tokenStorage: tokenStorage,
  );
});

class SyncNotifier extends StateNotifier<SyncState> {
  final SyncEngine _engine;
  final Ref _ref;
  Timer? _periodicTimer;

  SyncNotifier(this._engine, this._ref) : super(const SyncState()) {
    _init();
  }

  void _init() {
    refreshPendingCount();

    // Trigger initial sync on application launch
    Future.microtask(() => syncNow());

    // Auto-check pending count and sync periodically (every 60 seconds)
    _periodicTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      syncNow();
    });
  }

  Future<void> refreshPendingCount() async {
    final count = await _engine.getPendingOperationsCount();
    state = state.copyWith(
      pendingCount: count,
      status: count > 0 ? (state.status == SyncStatusState.syncing ? SyncStatusState.syncing : SyncStatusState.pending) : state.status,
    );
  }

  Future<SyncResult> syncNow() async {
    final pendingCount = await _engine.getPendingOperationsCount();
    state = state.copyWith(
      status: SyncStatusState.syncing,
      pendingCount: pendingCount,
      errorMessage: null,
    );

    final result = await _engine.synchronize();

    final remainingPending = await _engine.getPendingOperationsCount();

    if (result.isSuccess) {
      state = state.copyWith(
        status: remainingPending > 0 ? SyncStatusState.pending : SyncStatusState.synced,
        pendingCount: remainingPending,
        lastSyncTime: DateTime.now(),
        errorMessage: null,
      );

      // Invalidate UI providers so data refreshes instantly
      _ref.invalidate(userAccountsProvider);
      _ref.invalidate(financialSummaryProvider);
      _ref.invalidate(recentTransactionsProvider);
      _ref.invalidate(filteredTransactionsProvider);
      _ref.invalidate(budgetsProvider);
      _ref.invalidate(savingsGoalsProvider);
      _ref.invalidate(debtsProvider);
    } else {
      state = state.copyWith(
        status: SyncStatusState.failed,
        pendingCount: remainingPending,
        errorMessage: result.error,
      );
    }

    return result;
  }

  @override
  void dispose() {
    _periodicTimer?.cancel();
    super.dispose();
  }
}

final syncProvider = StateNotifierProvider<SyncNotifier, SyncState>((ref) {
  final engine = ref.watch(syncEngineProvider);
  return SyncNotifier(engine, ref);
});
