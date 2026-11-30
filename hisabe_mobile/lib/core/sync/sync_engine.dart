import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../errors/failures.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';
import '../storage/token_storage.dart';

enum SyncStatusState {
  synced,
  pending,
  syncing,
  failed,
}

class SyncState {
  final SyncStatusState status;
  final int pendingCount;
  final DateTime? lastSyncTime;
  final String? errorMessage;

  const SyncState({
    this.status = SyncStatusState.synced,
    this.pendingCount = 0,
    this.lastSyncTime,
    this.errorMessage,
  });

  SyncState copyWith({
    SyncStatusState? status,
    int? pendingCount,
    DateTime? lastSyncTime,
    String? errorMessage,
  }) {
    return SyncState(
      status: status ?? this.status,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncTime: lastSyncTime ?? this.lastSyncTime,
      errorMessage: errorMessage,
    );
  }
}

class SyncEngine {
  final ApiClient _apiClient;
  final AppDatabase _db;
  final TokenStorage _tokenStorage;
  static const String _lastSyncKey = 'hisabe_last_sync_time';

  SyncEngine({
    required ApiClient apiClient,
    required AppDatabase db,
    required TokenStorage tokenStorage,
  })  : _apiClient = apiClient,
        _db = db,
        _tokenStorage = tokenStorage;

  /// Performs full bidirectional sync: Uploads outbox then downloads delta changes.
  Future<SyncResult> synchronize() async {
    final pushResult = await pushLocalChanges();
    final pullResult = await pullRemoteChanges();

    final isSuccess = pushResult.isSuccess && pullResult.isSuccess;
    final errorMessage = pushResult.error ?? pullResult.error;

    return SyncResult(
      isSuccess: isSuccess,
      pushedCount: pushResult.appliedCount,
      pulledCount: pullResult.pulledCount,
      error: errorMessage,
    );
  }

  /// PUSH: Uploads pending local mutations to backend
  Future<PushResult> pushLocalChanges() async {
    try {
      // 1. Fetch pending outbox items
      final pendingRows = await (_db.select(_db.localSyncQueue)
            ..where((q) => q.status.equals('pending') | q.status.equals('failed'))
            ..orderBy([(q) => OrderingTerm(expression: q.createdAt)])
            ..limit(50))
          .get();

      if (pendingRows.isEmpty) {
        return const PushResult(isSuccess: true, appliedCount: 0);
      }

      // Mark as syncing
      final opIds = pendingRows.map((r) => r.id).toList();
      await (_db.update(_db.localSyncQueue)..where((q) => q.id.isIn(opIds))).write(
        const LocalSyncQueueCompanion(status: Value('syncing')),
      );

      final operationsPayload = pendingRows.map((row) {
        Map<String, dynamic> parsedPayload = {};
        try {
          parsedPayload = jsonDecode(row.payload) as Map<String, dynamic>;
        } catch (_) {}

        return {
          'operationId': row.id,
          'entityType': row.entityType,
          'entityId': row.entityId,
          'action': row.action,
          'payload': parsedPayload,
          'createdAt': row.createdAt.toIso8601String(),
        };
      }).toList();

      final response = await _apiClient.post(
        ApiEndpoints.syncPush,
        data: {'operations': operationsPayload},
      );

      final rawResults = (response['results'] as List?) ?? [];
      int appliedCount = 0;

      for (final res in rawResults) {
        final opId = res['operationId']?.toString();
        final entityId = res['entityId']?.toString();
        final status = res['status']?.toString();
        final errorMsg = res['error']?.toString();

        if (status == 'applied' || status == 'skipped') {
          appliedCount++;
          // Remove from sync queue or mark completed
          await (_db.delete(_db.localSyncQueue)..where((q) => q.id.equals(opId ?? ''))).go();

          // Mark local entity as synced
          await _markEntitySynced(entityId);
        } else {
          // Operation rejected: increment retry and mark failed
          final row = pendingRows.firstWhere((r) => r.id == opId, orElse: () => pendingRows.first);
          final nextRetry = row.retryCount + 1;
          await (_db.update(_db.localSyncQueue)..where((q) => q.id.equals(opId ?? ''))).write(
            LocalSyncQueueCompanion(
              status: Value(nextRetry >= 5 ? 'failed' : 'pending'),
              retryCount: Value(nextRetry),
              lastError: Value(errorMsg ?? 'Server rejected operation'),
            ),
          );
        }
      }

      return PushResult(isSuccess: true, appliedCount: appliedCount);
    } catch (e) {
      // Revert in-flight syncing status to pending on network interruption
      await (_db.update(_db.localSyncQueue)..where((q) => q.status.equals('syncing'))).write(
        const LocalSyncQueueCompanion(status: Value('pending')),
      );

      String cleanMsg = 'Network sync failed';
      if (e is Failure) {
        cleanMsg = e.message;
      } else if (e is DioException) {
        cleanMsg = e.type == DioExceptionType.connectionError || e.type == DioExceptionType.connectionTimeout
            ? 'Server unreachable. Changes queued for next sync.'
            : (e.response?.data?['error']?.toString() ?? 'Sync request failed');
      }

      return PushResult(isSuccess: false, appliedCount: 0, error: cleanMsg);
    }
  }

  /// PULL: Downloads delta changes and tombstones from backend
  Future<PullResult> pullRemoteChanges() async {
    try {
      final lastSyncStr = await _getLastSyncTime();
      final queryParams = <String, dynamic>{
        if (lastSyncStr != null && lastSyncStr.isNotEmpty) 'since': lastSyncStr,
        'limit': 200,
      };

      final response = await _apiClient.get(
        ApiEndpoints.syncPull,
        queryParameters: queryParams,
      );

      final data = response['data'] as Map<String, dynamic>? ?? {};
      final tombstones = response['tombstones'] as Map<String, dynamic>? ?? {};
      final serverTimestamp = response['syncTimestamp']?.toString();

      int pulledCount = 0;

      // 1. Apply Accounts
      final remoteAccounts = (data['accounts'] as List?) ?? [];
      for (final a in remoteAccounts) {
        await _applyRemoteAccount(a as Map<String, dynamic>);
        pulledCount++;
      }

      // 2. Apply Transactions
      final remoteTxs = (data['transactions'] as List?) ?? [];
      for (final t in remoteTxs) {
        await _applyRemoteTransaction(t as Map<String, dynamic>);
        pulledCount++;
      }

      // 3. Apply Budgets
      final remoteBudgets = (data['budgets'] as List?) ?? [];
      for (final b in remoteBudgets) {
        await _applyRemoteBudget(b as Map<String, dynamic>);
        pulledCount++;
      }

      // 4. Apply Savings Goals
      final remoteGoals = (data['savingsGoals'] as List?) ?? [];
      for (final g in remoteGoals) {
        await _applyRemoteGoal(g as Map<String, dynamic>);
        pulledCount++;
      }

      // 5. Apply Debts
      final remoteDebts = (data['debts'] as List?) ?? [];
      for (final d in remoteDebts) {
        await _applyRemoteDebt(d as Map<String, dynamic>);
        pulledCount++;
      }

      // 6. Apply Categories
      final remoteCategories = (data['categories'] as List?) ?? [];
      for (final c in remoteCategories) {
        await _applyRemoteCategory(c as Map<String, dynamic>);
      }

      // 7. Apply Tombstones (Remote Deletions)
      await _applyTombstones(tombstones);

      // Save sync timestamp
      if (serverTimestamp != null) {
        await _saveLastSyncTime(serverTimestamp);
      }

      return PullResult(isSuccess: true, pulledCount: pulledCount);
    } catch (e) {
      String cleanMsg = 'Download delta failed';
      if (e is Failure) {
        cleanMsg = e.message;
      } else if (e is DioException) {
        cleanMsg = e.type == DioExceptionType.connectionError || e.type == DioExceptionType.connectionTimeout
            ? 'Server unreachable'
            : (e.response?.data?['error']?.toString() ?? 'Download failed');
      }
      return PullResult(isSuccess: false, pulledCount: 0, error: cleanMsg);
    }
  }

  /// Counts pending outbox items waiting for synchronization
  Future<int> getPendingOperationsCount() async {
    final countExp = _db.localSyncQueue.id.count();
    final query = _db.selectOnly(_db.localSyncQueue)
      ..where(_db.localSyncQueue.status.equals('pending') | _db.localSyncQueue.status.equals('failed'))
      ..addColumns([countExp]);
    final result = await query.getSingle();
    return result.read(countExp) ?? 0;
  }

  // --- Entity Updaters (Protected against overwriting local pending edits) ---

  Future<void> _markEntitySynced(String? entityId) async {
    if (entityId == null) return;
    await (_db.update(_db.localTransactions)..where((t) => t.id.equals(entityId)))
        .write(const LocalTransactionsCompanion(syncStatus: Value('synced')));
    await (_db.update(_db.localAccounts)..where((a) => a.id.equals(entityId)))
        .write(const LocalAccountsCompanion(syncStatus: Value('synced')));
    await (_db.update(_db.localBudgets)..where((b) => b.id.equals(entityId)))
        .write(const LocalBudgetsCompanion(syncStatus: Value('synced')));
    await (_db.update(_db.localSavingsGoals)..where((g) => g.id.equals(entityId)))
        .write(const LocalSavingsGoalsCompanion(syncStatus: Value('synced')));
    await (_db.update(_db.localDebts)..where((d) => d.id.equals(entityId)))
        .write(const LocalDebtsCompanion(syncStatus: Value('synced')));
    await (_db.update(_db.localReminders)..where((r) => r.id.equals(entityId)))
        .write(const LocalRemindersCompanion(syncStatus: Value('synced')));
  }

  Future<void> _applyRemoteAccount(Map<String, dynamic> a) async {
    final id = a['id']?.toString() ?? '';
    final existing = await (_db.select(_db.localAccounts)..where((acc) => acc.id.equals(id))).getSingleOrNull();

    // Do not overwrite if user has a pending local modification
    if (existing != null && existing.syncStatus != 'synced') return;

    final balance = (a['balance'] as num?)?.toDouble() ?? 0.0;
    final now = DateTime.now();

    await _db.into(_db.localAccounts).insertOnConflictUpdate(
      LocalAccountsCompanion(
        id: Value(id),
        userId: Value(a['userId']?.toString() ?? existing?.userId ?? 'local_user'),
        name: Value(a['name']?.toString() ?? 'Account'),
        type: Value(a['type']?.toString() ?? 'bank'),
        balance: Value(balance),
        currency: Value(a['currency']?.toString() ?? 'ETB'),
        isArchived: Value(a['isArchived'] == true),
        allowOverdraft: Value(a['allowOverdraft'] == true),
        syncStatus: const Value('synced'),
        createdAt: Value(existing?.createdAt ?? now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> _applyRemoteTransaction(Map<String, dynamic> t) async {
    final id = t['id']?.toString() ?? '';
    final existing = await (_db.select(_db.localTransactions)..where((tx) => tx.id.equals(id))).getSingleOrNull();

    if (existing != null && existing.syncStatus != 'synced') return;

    final amount = (t['amount'] as num?)?.toDouble() ?? 0.0;
    final date = DateTime.tryParse(t['transactionDate']?.toString() ?? '') ?? DateTime.now();

    await _db.into(_db.localTransactions).insertOnConflictUpdate(
      LocalTransactionsCompanion(
        id: Value(id),
        userId: Value(existing?.userId ?? 'local_user'),
        accountId: Value(t['accountId']?.toString() ?? ''),
        categoryName: Value(t['categoryName']?.toString() ?? 'General'),
        amount: Value(amount),
        type: Value(t['type']?.toString() ?? 'expense'),
        currency: Value(t['currency']?.toString() ?? 'ETB'),
        note: Value(t['note']?.toString()),
        transactionDate: Value(date),
        syncStatus: const Value('synced'),
        createdAt: Value(existing?.createdAt ?? date),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> _applyRemoteBudget(Map<String, dynamic> b) async {
    final id = b['id']?.toString() ?? '';
    final existing = await (_db.select(_db.localBudgets)..where((bg) => bg.id.equals(id))).getSingleOrNull();

    if (existing != null && existing.syncStatus != 'synced') return;

    final limit = (b['limit'] as num?)?.toDouble() ?? 0.0;
    final now = DateTime.now();

    await _db.into(_db.localBudgets).insertOnConflictUpdate(
      LocalBudgetsCompanion(
        id: Value(id),
        userId: Value(existing?.userId ?? 'local_user'),
        categoryId: Value(b['categoryId']?.toString()),
        categoryName: Value(b['category']?.toString() ?? 'General'),
        limitAmount: Value(limit),
        spentAmount: Value(existing?.spentAmount ?? 0.0),
        period: const Value('monthly'),
        currency: const Value('ETB'),
        month: Value((b['month'] as num?)?.toInt() ?? now.month),
        year: Value((b['year'] as num?)?.toInt() ?? now.year),
        syncStatus: const Value('synced'),
        createdAt: Value(existing?.createdAt ?? now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> _applyRemoteGoal(Map<String, dynamic> g) async {
    final id = g['id']?.toString() ?? '';
    final existing = await (_db.select(_db.localSavingsGoals)..where((goal) => goal.id.equals(id))).getSingleOrNull();

    if (existing != null && existing.syncStatus != 'synced') return;

    final target = (g['targetAmount'] as num?)?.toDouble() ?? 0.0;
    final current = (g['currentAmount'] as num?)?.toDouble() ?? 0.0;
    final targetDate = DateTime.tryParse(g['targetDate']?.toString() ?? '') ?? DateTime.now();
    final startDate = g['startDate'] != null ? DateTime.tryParse(g['startDate'].toString()) : existing?.startDate;
    final accountId = g['accountId']?.toString() ?? existing?.accountId;
    final frequency = g['contributionFrequency']?.toString() ?? existing?.contributionFrequency ?? 'monthly';
    final planned = (g['plannedContribution'] as num?)?.toDouble() ?? existing?.plannedContribution ?? 0.0;
    final status = g['status']?.toString() ?? existing?.status ?? 'active';

    await _db.into(_db.localSavingsGoals).insertOnConflictUpdate(
      LocalSavingsGoalsCompanion(
        id: Value(id),
        userId: Value(existing?.userId ?? 'local_user'),
        title: Value(g['title']?.toString() ?? 'Goal'),
        targetAmount: Value(target),
        currentAmount: Value(current),
        startDate: Value(startDate),
        targetDate: Value(targetDate),
        accountId: Value(accountId),
        contributionFrequency: Value(frequency),
        plannedContribution: Value(planned),
        status: Value(status),
        currency: const Value('ETB'),
        note: Value(g['note']?.toString()),
        syncStatus: const Value('synced'),
        createdAt: Value(existing?.createdAt ?? DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> _applyRemoteDebt(Map<String, dynamic> d) async {
    final id = d['id']?.toString() ?? '';
    final existing = await (_db.select(_db.localDebts)..where((debt) => debt.id.equals(id))).getSingleOrNull();

    if (existing != null && existing.syncStatus != 'synced') return;

    final amount = (d['amount'] as num?)?.toDouble() ?? 0.0;
    final paid = (d['paidAmount'] as num?)?.toDouble() ?? 0.0;
    final dueDate = d['dueDate'] != null ? DateTime.tryParse(d['dueDate'].toString()) : null;

    await _db.into(_db.localDebts).insertOnConflictUpdate(
      LocalDebtsCompanion(
        id: Value(id),
        userId: Value(existing?.userId ?? 'local_user'),
        accountId: Value(d['accountId']?.toString()),
        personName: Value(d['personName']?.toString() ?? 'Person'),
        type: Value(d['type']?.toString() ?? 'i_owe'),
        amount: Value(amount),
        paidAmount: Value(paid),
        currency: Value(d['currency']?.toString() ?? 'ETB'),
        dueDate: Value(dueDate),
        status: Value(d['status']?.toString() ?? (paid >= amount ? 'settled' : 'unsettled')),
        note: Value(d['note']?.toString()),
        syncStatus: const Value('synced'),
        createdAt: Value(existing?.createdAt ?? DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> _applyRemoteCategory(Map<String, dynamic> c) async {
    final id = c['id']?.toString() ?? '';
    final now = DateTime.now();
    await _db.into(_db.localCategories).insertOnConflictUpdate(
      LocalCategoriesCompanion(
        id: Value(id),
        userId: Value(c['userId']?.toString()),
        name: Value(c['name']?.toString() ?? 'General'),
        type: Value(c['type']?.toString() ?? 'expense'),
        icon: Value(c['icon']?.toString()),
        color: Value(c['color']?.toString()),
        syncStatus: const Value('synced'),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> _applyTombstones(Map<String, dynamic> tombstones) async {
    final now = DateTime.now();

    final txIds = (tombstones['transactions'] as List?)?.map((e) => e.toString()).toList() ?? [];
    if (txIds.isNotEmpty) {
      await (_db.update(_db.localTransactions)..where((t) => t.id.isIn(txIds))).write(
        LocalTransactionsCompanion(deletedAt: Value(now), syncStatus: const Value('synced')),
      );
    }

    final accIds = (tombstones['accounts'] as List?)?.map((e) => e.toString()).toList() ?? [];
    if (accIds.isNotEmpty) {
      await (_db.update(_db.localAccounts)..where((a) => a.id.isIn(accIds))).write(
        LocalAccountsCompanion(deletedAt: Value(now), syncStatus: const Value('synced')),
      );
    }

    final bgIds = (tombstones['budgets'] as List?)?.map((e) => e.toString()).toList() ?? [];
    if (bgIds.isNotEmpty) {
      await (_db.update(_db.localBudgets)..where((b) => b.id.isIn(bgIds))).write(
        LocalBudgetsCompanion(deletedAt: Value(now), syncStatus: const Value('synced')),
      );
    }

    final goalIds = (tombstones['savingsGoals'] as List?)?.map((e) => e.toString()).toList() ?? [];
    if (goalIds.isNotEmpty) {
      await (_db.update(_db.localSavingsGoals)..where((g) => g.id.isIn(goalIds))).write(
        LocalSavingsGoalsCompanion(deletedAt: Value(now), syncStatus: const Value('synced')),
      );
    }

    final debtIds = (tombstones['debts'] as List?)?.map((e) => e.toString()).toList() ?? [];
    if (debtIds.isNotEmpty) {
      await (_db.update(_db.localDebts)..where((d) => d.id.isIn(debtIds))).write(
        LocalDebtsCompanion(deletedAt: Value(now), syncStatus: const Value('synced')),
      );
    }
  }

  Future<String?> _getLastSyncTime() async {
    try {
      return await _tokenStorage.read(_lastSyncKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveLastSyncTime(String timestamp) async {
    try {
      await _tokenStorage.write(_lastSyncKey, timestamp);
    } catch (_) {}
  }
}

class PushResult {
  final bool isSuccess;
  final int appliedCount;
  final String? error;
  const PushResult({required this.isSuccess, required this.appliedCount, this.error});
}

class PullResult {
  final bool isSuccess;
  final int pulledCount;
  final String? error;
  const PullResult({required this.isSuccess, required this.pulledCount, this.error});
}

class SyncResult {
  final bool isSuccess;
  final int pushedCount;
  final int pulledCount;
  final String? error;
  const SyncResult({
    required this.isSuccess,
    required this.pushedCount,
    required this.pulledCount,
    this.error,
  });
}
