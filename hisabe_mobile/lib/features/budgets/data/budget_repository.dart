import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../domain/models/budget.dart';
import '../presentation/providers/budget_intelligence_provider.dart';
import 'budget_alert_service.dart';

class BudgetRepository {
  final ApiClient _apiClient;
  final AppDatabase? _db;
  final String _userId;
  final BudgetAlertService? _budgetAlertService;
  static const Uuid _uuid = Uuid();

  BudgetRepository({
    required ApiClient apiClient,
    AppDatabase? db,
    String userId = 'local_user',
    BudgetAlertService? budgetAlertService,
  }) : _apiClient = apiClient,
       _db = db,
       _userId = userId,
       _budgetAlertService = budgetAlertService;

  /// Fetch all budgets. Reads from local Drift DB first and calculates real spending dynamically.
  Future<List<Budget>> getBudgets() async {
    try {
      if (_db != null) {
        List<Budget> local;
        try {
          local = await _getLocalBudgets();
        } catch (_) {
          local = [];
        }

        // Speculative background sync without blocking local UI
        _fetchRemoteBudgets()
            .then((remote) => _upsertRemoteBudgets(remote))
            .catchError((_) {});

        if (local.isNotEmpty) return local;

        // Local DB empty — attempt a brief remote fetch
        try {
          final remote = await _fetchRemoteBudgets().timeout(
            const Duration(seconds: 4),
          );
          await _upsertRemoteBudgets(remote);
          return await _getLocalBudgets();
        } catch (_) {
          return local; // empty list — show empty state, never an error
        }
      }

      // No local DB — try remote, fall back to empty
      try {
        return await _fetchRemoteBudgets().timeout(const Duration(seconds: 4));
      } catch (_) {
        return [];
      }
    } catch (_) {
      return [];
    }
  }

  /// Create a new budget with local persistence and background API sync
  Future<Budget> createBudget({
    required String category,
    required double limit,
    String period = 'monthly',
    String currency = 'ETB',
  }) async {
    final budgetId = _uuid.v4();
    final now = DateTime.now();

    if (_db != null) {
      // Calculate any existing spending for this category in current month
      final spent = await _calculateLocalSpent(category, now.month, now.year);

      await _db!
          .into(_db!.localBudgets)
          .insert(
            LocalBudgetsCompanion(
              id: Value(budgetId),
              userId: Value(_userId),
              categoryName: Value(category.trim()),
              limitAmount: Value(limit),
              spentAmount: Value(spent),
              period: Value(period),
              currency: Value(currency),
              month: Value(now.month),
              year: Value(now.year),
              syncStatus: const Value('pending_create'),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      // Queue for Phase 2 sync
      await _db!
          .into(_db!.localSyncQueue)
          .insert(
            LocalSyncQueueCompanion(
              id: Value(_uuid.v4()),
              userId: Value(_userId),
              entityType: const Value('budget'),
              entityId: Value(budgetId),
              action: const Value('create'),
              payload: Value(
                jsonEncode({
                  'id': budgetId,
                  'category': category.trim(),
                  'limit': limit,
                  'period': period,
                  'currency': currency,
                }),
              ),
              createdAt: Value(now),
            ),
          );

      _tryRemoteCreate(
        budgetId: budgetId,
        category: category.trim(),
        limit: limit,
        period: period,
        currency: currency,
      );

      _budgetAlertService?.triggerCurrentPeriodCheck().catchError((_) => <int>[]);

      return Budget(
        id: budgetId,
        category: category.trim(),
        limit: limit,
        spent: spent,
        period: period,
        currency: currency,
      );
    }

    final response = await _apiClient.post(
      ApiEndpoints.budgets,
      data: {
        'category': category.trim(),
        'limit': limit,
        'period': period,
        'currency': currency,
      },
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? response;
    return Budget.fromJson(data);
  }

  /// Update an existing budget
  Future<Budget> updateBudget({
    required String budgetId,
    required String category,
    required double limit,
    String period = 'monthly',
  }) async {
    final now = DateTime.now();

    if (_db != null) {
      final spent = await _calculateLocalSpent(category, now.month, now.year);

      await (_db!.update(
        _db!.localBudgets,
      )..where((b) => b.id.equals(budgetId))).write(
        LocalBudgetsCompanion(
          categoryName: Value(category.trim()),
          limitAmount: Value(limit),
          period: Value(period),
          syncStatus: const Value('pending_update'),
          updatedAt: Value(now),
        ),
      );

      await _db!
          .into(_db!.localSyncQueue)
          .insert(
            LocalSyncQueueCompanion(
              id: Value(_uuid.v4()),
              userId: Value(_userId),
              entityType: const Value('budget'),
              entityId: Value(budgetId),
              action: const Value('update'),
              payload: Value(
                jsonEncode({
                  'id': budgetId,
                  'category': category.trim(),
                  'limit': limit,
                  'period': period,
                }),
              ),
              createdAt: Value(now),
            ),
          );

      _tryRemoteUpdate(
        budgetId: budgetId,
        category: category.trim(),
        limit: limit,
        period: period,
      );

      _budgetAlertService?.triggerCurrentPeriodCheck().catchError((_) => <int>[]);

      return Budget(
        id: budgetId,
        category: category.trim(),
        limit: limit,
        spent: spent,
        period: period,
      );
    }

    final response = await _apiClient.put(
      '${ApiEndpoints.budgets}/$budgetId',
      data: {'category': category, 'limit': limit, 'period': period},
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? response;
    return Budget.fromJson(data);
  }

  /// Delete an existing budget
  Future<void> deleteBudget(String budgetId) async {
    final now = DateTime.now();

    if (_db != null) {
      await (_db!.update(
        _db!.localBudgets,
      )..where((b) => b.id.equals(budgetId))).write(
        LocalBudgetsCompanion(
          deletedAt: Value(now),
          syncStatus: const Value('pending_delete'),
          updatedAt: Value(now),
        ),
      );

      await _db!
          .into(_db!.localSyncQueue)
          .insert(
            LocalSyncQueueCompanion(
              id: Value(_uuid.v4()),
              userId: Value(_userId),
              entityType: const Value('budget'),
              entityId: Value(budgetId),
              action: const Value('delete'),
              payload: Value(jsonEncode({'id': budgetId})),
              createdAt: Value(now),
            ),
          );

      _tryRemoteDelete(budgetId);
      return;
    }

    await _apiClient.delete('${ApiEndpoints.budgets}/$budgetId');
  }

  // --- Internal Helpers ---

  Future<List<Budget>> _fetchRemoteBudgets() async {
    final response = await _apiClient.get(ApiEndpoints.budgets);
    final data = response['data'] as List? ?? response as List? ?? [];
    return data.map((json) => Budget.fromJson(json)).toList();
  }

  Future<List<Budget>> _getLocalBudgets() async {
    if (_db == null) return [];

    final rows = await (_db!.select(
      _db!.localBudgets,
    )..where((b) => b.userId.equals(_userId) & b.deletedAt.isNull())).get();

    final result = <Budget>[];
    for (final row in rows) {
      final dynamicSpent = await _calculateLocalSpent(
        row.categoryName,
        row.month,
        row.year,
      );
      final finalSpent = dynamicSpent > 0 ? dynamicSpent : row.spentAmount;

      result.add(
        Budget(
          id: row.id,
          category: row.categoryName,
          limit: row.limitAmount,
          spent: finalSpent,
          period: row.period,
          currency: row.currency,
          month: row.month,
          year: row.year,
        ),
      );
    }
    return result;
  }

  Future<double> _calculateLocalSpent(
    String categoryName,
    int month,
    int year,
  ) async {
    if (_db == null) return 0.0;

    final txs = await (_db!.select(_db!.localTransactions)
          ..where((t) => t.userId.equals(_userId) & t.deletedAt.isNull() & t.type.equals('expense')))
        .get();

    final budgetCat = categoryName.trim().toLowerCase();
    final isOverallBudget = budgetCat.isEmpty ||
        const ['monthly expenses', 'all', 'overall', 'general', 'total']
            .contains(budgetCat);

    double sum = 0.0;
    for (final tx in txs) {
      if (tx.transactionDate.month != month ||
          tx.transactionDate.year != year) {
        continue;
      }
      if (isOverallBudget) {
        sum += tx.amount;
        continue;
      }
      final txCat = tx.categoryName.trim().toLowerCase();
      if (txCat == budgetCat ||
          txCat.contains(budgetCat) ||
          budgetCat.contains(txCat)) {
        sum += tx.amount;
      }
    }
    return sum;
  }

  Future<void> _upsertRemoteBudgets(List<Budget> remoteList) async {
    if (_db == null || remoteList.isEmpty) return;
    final now = DateTime.now();

    for (final b in remoteList) {
      final local = await (_db!.select(
        _db!.localBudgets,
      )..where((row) => row.id.equals(b.id))).getSingleOrNull();

      if (local == null) {
        await _db!
            .into(_db!.localBudgets)
            .insert(
              LocalBudgetsCompanion(
                id: Value(b.id),
                userId: Value(_userId),
                categoryName: Value(b.category),
                limitAmount: Value(b.limit),
                spentAmount: Value(b.spent),
                period: Value(b.period),
                currency: Value(b.currency),
                month: Value(now.month),
                year: Value(now.year),
                syncStatus: const Value('synced'),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      } else if (local.syncStatus == 'synced') {
        await (_db!.update(
          _db!.localBudgets,
        )..where((row) => row.id.equals(b.id))).write(
          LocalBudgetsCompanion(
            categoryName: Value(b.category),
            limitAmount: Value(b.limit),
            spentAmount: Value(b.spent),
            period: Value(b.period),
            updatedAt: Value(now),
          ),
        );
      }
    }
  }

  void _tryRemoteCreate({
    required String budgetId,
    required String category,
    required double limit,
    required String period,
    required String currency,
  }) {
    _apiClient
        .post(
          ApiEndpoints.budgets,
          data: {
            'category': category,
            'limit': limit,
            'period': period,
            'currency': currency,
          },
        )
        .then((_) {
          if (_db != null) {
            (_db!.update(
              _db!.localBudgets,
            )..where((b) => b.id.equals(budgetId))).write(
              const LocalBudgetsCompanion(syncStatus: Value('synced')),
            );
          }
        })
        .catchError((_) {});
  }

  void _tryRemoteUpdate({
    required String budgetId,
    required String category,
    required double limit,
    required String period,
  }) {
    _apiClient
        .put(
          '${ApiEndpoints.budgets}/$budgetId',
          data: {'category': category, 'limit': limit, 'period': period},
        )
        .then((_) {
          if (_db != null) {
            (_db!.update(
              _db!.localBudgets,
            )..where((b) => b.id.equals(budgetId))).write(
              const LocalBudgetsCompanion(syncStatus: Value('synced')),
            );
          }
        })
        .catchError((_) {});
  }

  void _tryRemoteDelete(String budgetId) {
    _apiClient
        .delete('${ApiEndpoints.budgets}/$budgetId')
        .then((_) {
          if (_db != null) {
            (_db!.delete(
              _db!.localBudgets,
            )..where((b) => b.id.equals(budgetId))).go();
          }
        })
        .catchError((_) {});
  }
}

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final db = ref.watch(appDatabaseProvider);
  final userId = ref.watch(currentUserIdProvider);
  final alertService = ref.watch(budgetAlertServiceProvider);
  return BudgetRepository(
    apiClient: apiClient,
    db: db,
    userId: userId,
    budgetAlertService: alertService,
  );
});
