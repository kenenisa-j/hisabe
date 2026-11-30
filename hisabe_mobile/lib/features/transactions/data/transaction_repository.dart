import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../budgets/data/budget_alert_service.dart';
import '../../budgets/presentation/providers/budget_intelligence_provider.dart';
import '../domain/models/transaction.dart';

class TransactionRepository {
  final ApiClient _apiClient;
  final AppDatabase? _db;
  final String _userId;
  final BudgetAlertService? _budgetAlertService;
  static const Uuid _uuid = Uuid();

  TransactionRepository({
    required ApiClient apiClient,
    AppDatabase? db,
    String userId = 'local_user',
    BudgetAlertService? budgetAlertService,
  }) : _apiClient = apiClient,
       _db = db,
       _userId = userId,
       _budgetAlertService = budgetAlertService;

  /// Fetch all transactions with optional filters.
  /// Reads from local Drift DB first and syncs with remote when available.
  Future<List<TransactionModel>> getTransactions({
    String? accountId,
    String? type,
    String? category,
    String? startDate,
    String? endDate,
    int limit = 50,
  }) async {
    try {
      if (_db != null) {
        List<TransactionModel> local;
        try {
          local = await _getLocalTransactions(
            accountId: accountId,
            type: type,
            category: category,
            startDate: startDate,
            endDate: endDate,
            limit: limit,
          );
        } catch (_) {
          local = [];
        }

        // Speculative background sync without blocking local UI
        _fetchRemoteTransactions(
              accountId: accountId,
              type: type,
              category: category,
              startDate: startDate,
              endDate: endDate,
              limit: limit,
            )
            .then((remoteItems) => _upsertRemoteTransactions(remoteItems))
            .catchError((_) {});

        // Return local SQLite results immediately (0ms) so the UI never blocks
        // on network timeouts; background sync above updates local DB asynchronously.
        return local;
      }

      // No local DB — try remote, fall back to empty
      try {
        return await _fetchRemoteTransactions(
          accountId: accountId,
          type: type,
          category: category,
          startDate: startDate,
          endDate: endDate,
          limit: limit,
        ).timeout(const Duration(seconds: 4));
      } catch (_) {
        return [];
      }
    } catch (_) {
      return [];
    }
  }

  /// Fetch recent transactions for dashboard summary
  Future<List<TransactionModel>> getRecentTransactions({int limit = 5}) async {
    return getTransactions(limit: limit);
  }

  /// Fetch a single transaction by ID from local Drift SQLite or remote
  Future<TransactionModel?> getTransactionById(String transactionId) async {
    if (_db != null) {
      final r = await (_db!.select(_db!.localTransactions)
            ..where((t) => t.id.equals(transactionId)))
          .getSingleOrNull();
      if (r != null) {
        final acc = await (_db!.select(_db!.localAccounts)
              ..where((a) => a.id.equals(r.accountId)))
            .getSingleOrNull();
        return TransactionModel(
          id: r.id,
          amount: r.amount,
          type: TransactionType.fromString(r.type),
          category: r.categoryName,
          note: r.note,
          date: r.transactionDate,
          accountId: r.accountId,
          accountName: acc?.name,
          currency: r.currency,
        );
      }
    }

    try {
      final res = await _apiClient.get('${ApiEndpoints.transactions}/$transactionId');
      final data = res['data'] as Map<String, dynamic>?;
      if (data != null) {
        return TransactionModel.fromJson(data);
      }
    } catch (_) {}
    return null;
  }

  /// Submit a new transaction.
  /// Saves locally first, updates account balance, queues for sync, and attempts API post.
  Future<TransactionModel> createTransaction({
    required double amount,
    required String type,
    required String accountId,
    required String category,
    required DateTime date,
    String? note,
  }) async {
    final txId = _uuid.v4();
    final now = DateTime.now();
    final cleanNote = (note != null && note.trim().isNotEmpty)
        ? note.trim()
        : null;

    final localModel = TransactionModel(
      id: txId,
      amount: amount,
      type: TransactionType.fromString(type),
      category: category,
      note: cleanNote,
      date: date,
      accountId: accountId,
      currency: 'ETB',
    );

    if (_db != null) {
      // 1. Insert transaction into local Drift DB with pending_create status
      await _db!
          .into(_db!.localTransactions)
          .insert(
            LocalTransactionsCompanion(
              id: Value(txId),
              userId: Value(_userId),
              accountId: Value(accountId),
              categoryName: Value(category),
              amount: Value(amount),
              type: Value(type),
              currency: const Value('ETB'),
              note: Value(cleanNote),
              transactionDate: Value(date),
              syncStatus: const Value('pending_create'),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      // 2. Adjust local account balance atomically using exact integer cents
      final acc = await (_db!.select(
        _db!.localAccounts,
      )..where((a) => a.id.equals(accountId))).getSingleOrNull();
      if (acc != null) {
        final currentCents = (acc.balance * 100).round();
        final deltaCents = (amount * 100).round();
        final rawNewCents = type == 'income'
            ? currentCents + deltaCents
            : currentCents - deltaCents;
        final newCents = rawNewCents < 0 ? 0 : rawNewCents;
        final newBalance = newCents / 100.0;
        await (_db!.update(
          _db!.localAccounts,
        )..where((a) => a.id.equals(accountId))).write(
          LocalAccountsCompanion(
            balance: Value(newBalance),
            updatedAt: Value(now),
          ),
        );
      }

      // 3. Queue into localSyncQueue for Phase 2 outbox synchronization
      final payload = jsonEncode({
        'id': txId,
        'amount': amount,
        'type': type,
        'accountId': accountId,
        'category': category,
        'date': date.toIso8601String(),
        'note': cleanNote,
      });

      await _db!
          .into(_db!.localSyncQueue)
          .insert(
            LocalSyncQueueCompanion(
              id: Value(_uuid.v4()),
              userId: Value(_userId),
              entityType: const Value('transaction'),
              entityId: Value(txId),
              action: const Value('create'),
              payload: Value(payload),
              createdAt: Value(now),
            ),
          );

      // 4. Speculatively attempt remote API call
      _tryRemoteCreate(
        txId: txId,
        amount: amount,
        type: type,
        accountId: accountId,
        category: category,
        date: date,
        note: cleanNote,
      );

      // 5. Evaluate budget threshold alerts offline if this is an expense
      if (type.toLowerCase() == 'expense' && _budgetAlertService != null) {
        _budgetAlertService!.triggerCurrentPeriodCheck().catchError(
          (_) => <int>[],
        );
      }

      return localModel;
    }

    // Direct remote creation fallback if db is not supplied
    return await _remoteCreateDirect(
      amount: amount,
      type: type,
      accountId: accountId,
      category: category,
      date: date,
      note: cleanNote,
    );
  }

  /// Update an existing transaction.
  /// Updates local record, adjusts account balance difference, queues update, and syncs.
  Future<TransactionModel> updateTransaction({
    required String transactionId,
    required double amount,
    required String type,
    required String accountId,
    required String category,
    required DateTime date,
    String? note,
  }) async {
    final now = DateTime.now();
    final cleanNote = (note != null && note.trim().isNotEmpty)
        ? note.trim()
        : null;

    if (_db != null) {
      final oldTx = await (_db!.select(
        _db!.localTransactions,
      )..where((t) => t.id.equals(transactionId))).getSingleOrNull();

      if (oldTx != null) {
        // Adjust account balance by reversing old effect on old account,
        // and applying new effect on new account (handling account switching correctly).
        final isSameAccount = oldTx.accountId == accountId;

        if (isSameAccount) {
          final acc = await (_db!.select(
            _db!.localAccounts,
          )..where((a) => a.id.equals(accountId))).getSingleOrNull();
          if (acc != null) {
            double adjusted = acc.balance;
            if (oldTx.type == 'income') {
              adjusted -= oldTx.amount;
            } else if (oldTx.type == 'expense') {
              adjusted += oldTx.amount;
            }
            if (type == 'income') {
              adjusted += amount;
            } else if (type == 'expense') {
              adjusted -= amount;
            }

            await (_db!.update(
              _db!.localAccounts,
            )..where((a) => a.id.equals(accountId))).write(
              LocalAccountsCompanion(
                balance: Value(adjusted),
                updatedAt: Value(now),
              ),
            );
          }
        } else {
          // Different accounts: Revert old from old account, apply new to new account
          final oldAcc = await (_db!.select(
            _db!.localAccounts,
          )..where((a) => a.id.equals(oldTx.accountId))).getSingleOrNull();
          if (oldAcc != null) {
            double oldReversed = oldAcc.balance;
            if (oldTx.type == 'income') {
              oldReversed -= oldTx.amount;
            } else if (oldTx.type == 'expense') {
              oldReversed += oldTx.amount;
            }
            await (_db!.update(
              _db!.localAccounts,
            )..where((a) => a.id.equals(oldTx.accountId))).write(
              LocalAccountsCompanion(
                balance: Value(oldReversed),
                updatedAt: Value(now),
              ),
            );
          }

          final newAcc = await (_db!.select(
            _db!.localAccounts,
          )..where((a) => a.id.equals(accountId))).getSingleOrNull();
          if (newAcc != null) {
            double newAdjusted = newAcc.balance;
            if (type == 'income') {
              newAdjusted += amount;
            } else if (type == 'expense') {
              newAdjusted -= amount;
            }
            await (_db!.update(
              _db!.localAccounts,
            )..where((a) => a.id.equals(accountId))).write(
              LocalAccountsCompanion(
                balance: Value(newAdjusted),
                updatedAt: Value(now),
              ),
            );
          }
        }
      }

      await (_db!.update(
        _db!.localTransactions,
      )..where((t) => t.id.equals(transactionId))).write(
        LocalTransactionsCompanion(
          amount: Value(amount),
          type: Value(type),
          accountId: Value(accountId),
          categoryName: Value(category),
          transactionDate: Value(date),
          note: Value(cleanNote),
          syncStatus: const Value('pending_update'),
          updatedAt: Value(now),
        ),
      );

      // Queue for sync
      final payload = jsonEncode({
        'id': transactionId,
        'amount': amount,
        'type': type,
        'accountId': accountId,
        'category': category,
        'date': date.toIso8601String(),
        'note': cleanNote,
      });

      await _db!
          .into(_db!.localSyncQueue)
          .insert(
            LocalSyncQueueCompanion(
              id: Value(_uuid.v4()),
              userId: Value(_userId),
              entityType: const Value('transaction'),
              entityId: Value(transactionId),
              action: const Value('update'),
              payload: Value(payload),
              createdAt: Value(now),
            ),
          );

      // Speculatively update remote API
      _tryRemoteUpdate(
        transactionId: transactionId,
        amount: amount,
        type: type,
        accountId: accountId,
        category: category,
        date: date,
        note: cleanNote,
      );

      return TransactionModel(
        id: transactionId,
        amount: amount,
        type: TransactionType.fromString(type),
        category: category,
        note: cleanNote,
        date: date,
        accountId: accountId,
        currency: 'ETB',
      );
    }

    return await _remoteUpdateDirect(
      transactionId: transactionId,
      amount: amount,
      type: type,
      accountId: accountId,
      category: category,
      date: date,
      note: cleanNote,
    );
  }

  /// Delete an existing transaction with automatic local account balance reversal.
  Future<void> deleteTransaction(String transactionId) async {
    final now = DateTime.now();

    if (_db != null) {
      final oldTx = await (_db!.select(
        _db!.localTransactions,
      )..where((t) => t.id.equals(transactionId))).getSingleOrNull();

      if (oldTx != null) {
        // Reverse account balance
        final acc = await (_db!.select(
          _db!.localAccounts,
        )..where((a) => a.id.equals(oldTx.accountId))).getSingleOrNull();
        if (acc != null) {
          double reversed = acc.balance;
          if (oldTx.type == 'income') {
            reversed -= oldTx.amount;
          } else if (oldTx.type == 'expense') {
            reversed += oldTx.amount;
          }
          await (_db!.update(
            _db!.localAccounts,
          )..where((a) => a.id.equals(oldTx.accountId))).write(
            LocalAccountsCompanion(
              balance: Value(reversed),
              updatedAt: Value(now),
            ),
          );
        }

        // Soft delete transaction
        await (_db!.update(
          _db!.localTransactions,
        )..where((t) => t.id.equals(transactionId))).write(
          LocalTransactionsCompanion(
            deletedAt: Value(now),
            syncStatus: const Value('pending_delete'),
            updatedAt: Value(now),
          ),
        );

        // Queue deletion in sync queue
        await _db!
            .into(_db!.localSyncQueue)
            .insert(
              LocalSyncQueueCompanion(
                id: Value(_uuid.v4()),
                userId: Value(_userId),
                entityType: const Value('transaction'),
                entityId: Value(transactionId),
                action: const Value('delete'),
                payload: Value(jsonEncode({'id': transactionId})),
                createdAt: Value(now),
              ),
            );
      }

      // Speculatively delete on remote
      _tryRemoteDelete(transactionId);
      return;
    }

    await _apiClient.delete('${ApiEndpoints.transactions}/$transactionId');
  }

  /// Batch synchronizes multiple detected transactions in a single call.
  /// If the network or remote API is unavailable, saves locally in Drift DB
  /// with pending_create sync queue items so confirmed SMS transactions are NEVER lost offline.
  Future<List<TransactionModel>> syncBatchTransactions(
    List<Map<String, dynamic>> items,
  ) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.transactionsSync,
        data: {'transactions': items},
      );

      final rawList = response['data'] as List? ?? [];
      final models = rawList
          .map((json) => TransactionModel.fromJson(json as Map<String, dynamic>))
          .toList();

      if (_db != null) {
        await _upsertRemoteTransactions(models);
      }

      return models;
    } catch (_) {
      // Offline fallback: persist all confirmed SMS transactions locally and queue for push
      if (_db != null) {
        final List<TransactionModel> fallbackModels = [];
        final now = DateTime.now();

        for (final item in items) {
          final txId = _uuid.v4();
          final amount = (item['amount'] as num).toDouble();
          final type = (item['type'] as String).toLowerCase();
          final accountId = item['accountId'] as String;
          final category = (item['category'] as String?) ?? 'General';
          final dateStr = item['date'] as String?;
          final date = dateStr != null ? DateTime.tryParse(dateStr) ?? now : now;
          final note = item['note'] as String?;

          // Insert into local transactions
          await _db!.into(_db!.localTransactions).insert(
                LocalTransactionsCompanion(
                  id: Value(txId),
                  userId: Value(_userId),
                  accountId: Value(accountId),
                  categoryName: Value(category),
                  amount: Value(amount),
                  type: Value(type),
                  currency: const Value('ETB'),
                  note: Value(note),
                  transactionDate: Value(date),
                  syncStatus: const Value('pending_create'),
                  createdAt: Value(now),
                  updatedAt: Value(now),
                ),
              );

          // Update local account balance
          final acc = await (_db!.select(
            _db!.localAccounts,
          )..where((a) => a.id.equals(accountId))).getSingleOrNull();
          if (acc != null) {
            final delta = type == 'income' ? amount : -amount;
            await (_db!.update(
              _db!.localAccounts,
            )..where((a) => a.id.equals(accountId))).write(
              LocalAccountsCompanion(
                balance: Value(acc.balance + delta),
                updatedAt: Value(now),
              ),
            );
          }

          // Enqueue in local sync queue
          await _db!.into(_db!.localSyncQueue).insert(
                LocalSyncQueueCompanion(
                  id: Value(_uuid.v4()),
                  userId: Value(_userId),
                  entityType: const Value('transaction'),
                  entityId: Value(txId),
                  action: const Value('create'),
                  payload: Value(jsonEncode(item)),
                  createdAt: Value(now),
                ),
              );

          fallbackModels.add(
            TransactionModel(
              id: txId,
              accountId: accountId,
              amount: amount,
              type: TransactionType.fromString(type),
              category: category,
              date: date,
              note: note,
            ),
          );
        }

        return fallbackModels;
      }
      rethrow;
    }
  }

  // --- Internal Helpers ---

  Future<List<TransactionModel>> _fetchRemoteTransactions({
    String? accountId,
    String? type,
    String? category,
    String? startDate,
    String? endDate,
    int limit = 50,
  }) async {
    final queryParams = <String, dynamic>{
      'limit': limit,
      if (accountId != null && accountId.isNotEmpty) 'accountId': accountId,
      if (type != null && type.isNotEmpty) 'type': type,
      if (category != null && category.isNotEmpty) 'category': category,
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
    };

    final response = await _apiClient.get(
      ApiEndpoints.transactions,
      queryParameters: queryParams,
    );

    final data = response['data'] as List? ?? response as List? ?? [];
    return data
        .map((json) => TransactionModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<List<TransactionModel>> _getLocalTransactions({
    String? accountId,
    String? type,
    String? category,
    String? startDate,
    String? endDate,
    int limit = 50,
  }) async {
    if (_db == null) return [];

    final query = _db!.select(_db!.localTransactions)
      ..where((t) => t.userId.equals(_userId) & t.deletedAt.isNull());

    if (accountId != null && accountId.isNotEmpty) {
      query.where((t) => t.accountId.equals(accountId));
    }
    if (type != null && type.isNotEmpty) {
      query.where((t) => t.type.equals(type));
    }
    if (category != null && category.isNotEmpty) {
      query.where((t) => t.categoryName.equals(category));
    }
    if (startDate != null) {
      final parsed = DateTime.tryParse(startDate);
      if (parsed != null) {
        query.where((t) => t.transactionDate.isBiggerOrEqualValue(parsed));
      }
    }
    if (endDate != null) {
      final parsed = DateTime.tryParse(endDate);
      if (parsed != null) {
        query.where((t) => t.transactionDate.isSmallerOrEqualValue(parsed));
      }
    }

    query.orderBy([
      (t) =>
          OrderingTerm(expression: t.transactionDate, mode: OrderingMode.desc),
    ]);
    query.limit(limit);

    final rows = await query.get();

    // Map rows to TransactionModel, resolving account name if account exists locally
    final accounts = await (_db!.select(_db!.localAccounts)).get();
    final accountMap = {for (final a in accounts) a.id: a.name};

    return rows.map((r) {
      return TransactionModel(
        id: r.id,
        amount: r.amount,
        type: TransactionType.fromString(r.type),
        category: r.categoryName,
        note: r.note,
        date: r.transactionDate,
        accountId: r.accountId,
        accountName: accountMap[r.accountId],
        destinationAccountId: r.destinationAccountId,
        destinationAccountName: accountMap[r.destinationAccountId],
        currency: r.currency,
      );
    }).toList();
  }

  Future<void> _upsertRemoteTransactions(
    List<TransactionModel> remoteItems,
  ) async {
    if (_db == null || remoteItems.isEmpty) return;

    for (final item in remoteItems) {
      final local = await (_db!.select(
        _db!.localTransactions,
      )..where((t) => t.id.equals(item.id))).getSingleOrNull();

      // Only insert or update if not pending local modifications
      if (local == null) {
        await _db!
            .into(_db!.localTransactions)
            .insert(
              LocalTransactionsCompanion(
                id: Value(item.id),
                userId: Value(_userId),
                accountId: Value(item.accountId),
                destinationAccountId: Value(item.destinationAccountId),
                categoryName: Value(item.category),
                amount: Value(item.amount),
                type: Value(item.type.value),
                currency: Value(item.currency),
                note: Value(item.note),
                transactionDate: Value(item.date),
                syncStatus: const Value('synced'),
                createdAt: Value(item.date),
                updatedAt: Value(DateTime.now()),
              ),
            );
      } else if (local.syncStatus == 'synced') {
        await (_db!.update(
          _db!.localTransactions,
        )..where((t) => t.id.equals(item.id))).write(
          LocalTransactionsCompanion(
            amount: Value(item.amount),
            type: Value(item.type.value),
            categoryName: Value(item.category),
            note: Value(item.note),
            transactionDate: Value(item.date),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
    }
  }

  Future<TransactionModel> _remoteCreateDirect({
    required double amount,
    required String type,
    required String accountId,
    required String category,
    required DateTime date,
    String? note,
  }) async {
    final idempotencyKey = _uuid.v4();
    final response = await _apiClient.post(
      ApiEndpoints.transactions,
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      data: {
        'amount': amount,
        'type': type,
        'accountId': accountId,
        'category': category,
        'date': date.toIso8601String(),
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? response;
    return TransactionModel.fromJson(data);
  }

  Future<TransactionModel> _remoteUpdateDirect({
    required String transactionId,
    required double amount,
    required String type,
    required String accountId,
    required String category,
    required DateTime date,
    String? note,
  }) async {
    final response = await _apiClient.put(
      '${ApiEndpoints.transactions}/$transactionId',
      data: {
        'amount': amount,
        'type': type,
        'accountId': accountId,
        'category': category,
        'date': date.toIso8601String(),
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? response;
    return TransactionModel.fromJson(data);
  }

  void _tryRemoteCreate({
    required String txId,
    required double amount,
    required String type,
    required String accountId,
    required String category,
    required DateTime date,
    String? note,
  }) {
    _apiClient
        .post(
          ApiEndpoints.transactions,
          options: Options(headers: {'Idempotency-Key': txId}),
          data: {
            'amount': amount,
            'type': type,
            'accountId': accountId,
            'category': category,
            'date': date.toIso8601String(),
            if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          },
        )
        .then((response) {
          if (_db != null) {
            (_db!.update(
              _db!.localTransactions,
            )..where((t) => t.id.equals(txId))).write(
              const LocalTransactionsCompanion(syncStatus: Value('synced')),
            );
          }
        })
        .catchError((_) {
          // Retained in localSyncQueue for Phase 2 outbox synchronization
        });
  }

  void _tryRemoteUpdate({
    required String transactionId,
    required double amount,
    required String type,
    required String accountId,
    required String category,
    required DateTime date,
    String? note,
  }) {
    _apiClient
        .put(
          '${ApiEndpoints.transactions}/$transactionId',
          data: {
            'amount': amount,
            'type': type,
            'accountId': accountId,
            'category': category,
            'date': date.toIso8601String(),
            if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          },
        )
        .then((_) {
          if (_db != null) {
            (_db!.update(
              _db!.localTransactions,
            )..where((t) => t.id.equals(transactionId))).write(
              const LocalTransactionsCompanion(syncStatus: Value('synced')),
            );
          }
        })
        .catchError((_) {});
  }

  void _tryRemoteDelete(String transactionId) {
    _apiClient
        .delete('${ApiEndpoints.transactions}/$transactionId')
        .then((_) {
          if (_db != null) {
            (_db!.delete(
              _db!.localTransactions,
            )..where((t) => t.id.equals(transactionId))).go();
          }
        })
        .catchError((_) {});
  }
}

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final db = ref.watch(appDatabaseProvider);
  final userId = ref.watch(currentUserIdProvider);
  final alertService = ref.watch(budgetAlertServiceProvider);
  return TransactionRepository(
    apiClient: apiClient,
    db: db,
    userId: userId,
    budgetAlertService: alertService,
  );
});

final transactionsProvider = FutureProvider.autoDispose<List<TransactionModel>>(
  (ref) async {
    final repository = ref.watch(transactionRepositoryProvider);
    return await repository.getTransactions();
  },
);
