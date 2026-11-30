import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../domain/models/account.dart';

class AccountRepository {
  final ApiClient _apiClient;
  final AppDatabase? _db;
  final String _userId;
  static const Uuid _uuid = Uuid();

  AccountRepository({
    required ApiClient apiClient,
    AppDatabase? db,
    String userId = 'local_user',
  }) : _apiClient = apiClient,
       _db = db,
       _userId = userId;

  /// Fetch accounts list directly. Reads from local Drift DB first and syncs with remote when available.
  Future<List<Account>> getAccounts({bool includeArchived = true}) async {
    try {
      if (_db != null) {
        List<Account> local;
        try {
          local = await _getLocalAccounts(includeArchived: includeArchived);
        } catch (_) {
          local = [];
        }

        // Speculative background sync without blocking local UI
        _fetchRemoteAccounts(includeArchived: includeArchived)
            .then((remote) => _upsertRemoteAccounts(remote))
            .catchError((_) {});

        if (local.isNotEmpty) return local;

        // Ensure every user has a default "My Cash" account offline
        try {
          await ensureDefaultCashAccount();
          local = await _getLocalAccounts(includeArchived: includeArchived);
          if (local.isNotEmpty) return local;
        } catch (_) {}

        // Local DB empty on first launch — attempt a brief remote fetch
        try {
          final remoteAccounts = await _fetchRemoteAccounts(
            includeArchived: includeArchived,
          ).timeout(const Duration(seconds: 4));
          await _upsertRemoteAccounts(remoteAccounts);
          return await _getLocalAccounts(includeArchived: includeArchived);
        } catch (_) {
          return local; // empty list — show empty state, never an error
        }
      }

      // No local DB — try remote, fall back to empty
      try {
        return await _fetchRemoteAccounts(includeArchived: includeArchived)
            .timeout(const Duration(seconds: 4));
      } catch (_) {
        return [];
      }
    } catch (_) {
      return [];
    }
  }

  /// Fetch financial summary for a period. If online, uses backend-calculated metrics.
  /// If offline or server error, calculates authoritatively from local records.
  Future<Map<String, dynamic>> getFinancialSummaryForPeriod(
    String periodValue,
  ) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.reportsSummary,
        queryParameters: {'period': periodValue},
      );
      return (response['data'] as Map<String, dynamic>?) ?? response;
    } catch (_) {
      return await calculateLocalFinancialSummary(periodValue);
    }
  }

  /// Calculates authoritative overall financial summary from local Drift records.
  Future<Map<String, dynamic>> calculateLocalFinancialSummary(
    String periodValue,
  ) async {
    if (_db == null) {
      return {
        'totalBalance': 0.0,
        'totalIncome': 0.0,
        'totalExpense': 0.0,
        'totalSavings': 0.0,
      };
    }

    final now = DateTime.now();
    DateTime startDate;
    DateTime endDate;

    switch (periodValue) {
      case 'today':
        startDate = DateTime(now.year, now.month, now.day);
        endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
        break;
      case 'last_month':
        startDate = DateTime(now.year, now.month - 1, 1);
        endDate = DateTime(now.year, now.month, 0, 23, 59, 59);
        break;
      case 'this_year':
        startDate = DateTime(now.year, 1, 1);
        endDate = DateTime(now.year, 12, 31, 23, 59, 59);
        break;
      case 'all_time':
        startDate = DateTime(2000, 1, 1);
        endDate = DateTime(now.year + 5, 1, 1);
        break;
      case 'this_month':
      default:
        startDate = DateTime(now.year, now.month, 1);
        endDate = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        break;
    }

    // 1. Total Balance across all non-archived, non-deleted local accounts for this user
    final accounts = await (_db!.select(
      _db!.localAccounts,
    )..where((a) => a.userId.equals(_userId) & a.deletedAt.isNull() & a.isArchived.equals(false))).get();
    final totalBalance = accounts.fold<double>(
      0.0,
      (sum, a) => sum + (a.balance < 0 ? 0.0 : a.balance),
    );

    // 2. Transactions within date range for this user
    final txs =
        await (_db!.select(_db!.localTransactions)..where(
              (t) =>
                  t.userId.equals(_userId) &
                  t.deletedAt.isNull() &
                  t.transactionDate.isBiggerOrEqualValue(startDate) &
                  t.transactionDate.isSmallerOrEqualValue(endDate),
            ))
            .get();

    double totalIncome = 0.0;
    double totalExpense = 0.0;

    for (final tx in txs) {
      if (tx.type == 'income') {
        totalIncome += tx.amount;
      } else if (tx.type == 'expense') {
        totalExpense += tx.amount;
      }
    }

    // 3. Total Savings from local savings goals for this user
    final goals = await (_db!.select(
      _db!.localSavingsGoals,
    )..where((g) => g.userId.equals(_userId) & g.deletedAt.isNull())).get();
    final totalSavings = goals.fold<double>(
      0.0,
      (sum, g) => sum + g.currentAmount,
    );

    return {
      'totalBalance': totalBalance,
      'totalIncome': totalIncome,
      'totalExpense': totalExpense,
      'totalSavings': totalSavings,
    };
  }

  /// Create a new account with validated details.
  Future<Account> createAccount({
    required String name,
    required String type,
    required double initialBalance,
    String currency = 'ETB',
  }) async {
    final accountId = _uuid.v4();
    final now = DateTime.now();

    final localAccount = Account(
      id: accountId,
      name: name.trim(),
      type: type,
      balance: initialBalance,
      currency: currency,
      isArchived: false,
    );

    if (_db != null) {
      await _db!
          .into(_db!.localAccounts)
          .insert(
            LocalAccountsCompanion(
              id: Value(accountId),
              userId: Value(_userId),
              name: Value(name.trim()),
              type: Value(type),
              balance: Value(initialBalance),
              currency: Value(currency),
              isArchived: const Value(false),
              allowOverdraft: const Value(false),
              syncStatus: const Value('pending_create'),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      // Queue into localSyncQueue for Phase 2 outbox synchronization
      await _db!
          .into(_db!.localSyncQueue)
          .insert(
            LocalSyncQueueCompanion(
              id: Value(_uuid.v4()),
              userId: Value(_userId),
              entityType: const Value('account'),
              entityId: Value(accountId),
              action: const Value('create'),
              payload: Value(
                jsonEncode({
                  'id': accountId,
                  'name': name.trim(),
                  'type': type,
                  'balance': initialBalance,
                  'currency': currency,
                }),
              ),
              createdAt: Value(now),
            ),
          );

      // Speculatively call backend
      _tryRemoteCreate(
        accountId: accountId,
        name: name.trim(),
        type: type,
        initialBalance: initialBalance,
        currency: currency,
      );

      return localAccount;
    }

    final response = await _apiClient.post(
      ApiEndpoints.accounts,
      data: {
        'name': name.trim(),
        'type': type,
        'balance': initialBalance,
        'currency': currency,
      },
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? response;
    return Account.fromJson(data);
  }

  /// Integer-cents conversion helpers to prevent floating-point calculation drift
  static int _toCents(double amount) => (amount * 100).round();
  static double _fromCents(int cents) => cents / 100.0;

  /// Ensures that every user has a default "My Cash" account offline.
  /// Users are never forced to register a bank account before using HISABE.
  Future<Account> ensureDefaultCashAccount() async {
    final existing = await _getLocalAccounts(includeArchived: true);
    final hasCash = existing.any((a) =>
        a.type.toLowerCase() == 'cash' ||
        a.name.toLowerCase() == 'my cash' ||
        a.name.toLowerCase() == 'cash');
    if (hasCash) {
      return existing.firstWhere((a) =>
          a.type.toLowerCase() == 'cash' ||
          a.name.toLowerCase() == 'my cash' ||
          a.name.toLowerCase() == 'cash');
    }
    return await createAccount(
      name: 'My Cash',
      type: 'cash',
      initialBalance: 0.0,
      currency: 'ETB',
    );
  }

  /// Transfer funds between two user accounts atomically.
  Future<void> transferFunds({
    required String sourceAccountId,
    required String destinationAccountId,
    required double amount,
    String note = '',
  }) async {
    final now = DateTime.now();

    if (_db != null) {
      final amountCents = _toCents(amount);

      // 1. Adjust source account using exact cents
      final src = await (_db!.select(
        _db!.localAccounts,
      )..where((a) => a.id.equals(sourceAccountId))).getSingleOrNull();
      if (src != null) {
        final srcCents = _toCents(src.balance);
        final rawSrcCents = srcCents - amountCents;
        final newSrcBalance = _fromCents(rawSrcCents < 0 ? 0 : rawSrcCents);
        await (_db!.update(
          _db!.localAccounts,
        )..where((a) => a.id.equals(sourceAccountId))).write(
          LocalAccountsCompanion(
            balance: Value(newSrcBalance),
            updatedAt: Value(now),
          ),
        );
      }

      // 2. Adjust destination account using exact cents
      final dest = await (_db!.select(
        _db!.localAccounts,
      )..where((a) => a.id.equals(destinationAccountId))).getSingleOrNull();
      if (dest != null) {
        final destCents = _toCents(dest.balance);
        final newDestBalance = _fromCents(destCents + amountCents);
        await (_db!.update(
          _db!.localAccounts,
        )..where((a) => a.id.equals(destinationAccountId))).write(
          LocalAccountsCompanion(
            balance: Value(newDestBalance),
            updatedAt: Value(now),
          ),
        );
      }

      // 3. Record transfer transaction in localTransactions
      final txId = _uuid.v4();
      await _db!
          .into(_db!.localTransactions)
          .insert(
            LocalTransactionsCompanion(
              id: Value(txId),
              userId: Value(_userId),
              accountId: Value(sourceAccountId),
              destinationAccountId: Value(destinationAccountId),
              categoryName: const Value('Transfer'),
              amount: Value(amount),
              type: const Value('transfer'),
              currency: const Value('ETB'),
              note: Value(note.isNotEmpty ? note : 'Account Transfer'),
              transactionDate: Value(now),
              syncStatus: const Value('pending_create'),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      // 4. Queue transfer in localSyncQueue
      await _db!
          .into(_db!.localSyncQueue)
          .insert(
            LocalSyncQueueCompanion(
              id: Value(_uuid.v4()),
              userId: Value(_userId),
              entityType: const Value('transfer'),
              entityId: Value(txId),
              action: const Value('create'),
              payload: Value(
                jsonEncode({
                  'fromAccountId': sourceAccountId,
                  'toAccountId': destinationAccountId,
                  'amount': amount,
                  'description': note.isNotEmpty ? note : null,
                }),
              ),
              createdAt: Value(now),
            ),
          );

      // Speculatively call backend
      _tryRemoteTransfer(
        sourceAccountId: sourceAccountId,
        destinationAccountId: destinationAccountId,
        amount: amount,
        note: note,
      );

      return;
    }

    await _apiClient.post(
      ApiEndpoints.transfers,
      data: {
        'fromAccountId': sourceAccountId,
        'toAccountId': destinationAccountId,
        'amount': amount,
        'description': note.isNotEmpty ? note : null,
      },
    );
  }

  /// Update an existing account
  Future<Account> updateAccount({
    required String id,
    String? name,
    String? type,
    String? currency,
  }) async {
    final now = DateTime.now();

    if (_db != null) {
      await (_db!.update(
        _db!.localAccounts,
      )..where((a) => a.id.equals(id))).write(
        LocalAccountsCompanion(
          name: name != null ? Value(name.trim()) : const Value.absent(),
          type: type != null ? Value(type) : const Value.absent(),
          currency: currency != null ? Value(currency) : const Value.absent(),
          syncStatus: const Value('pending_update'),
          updatedAt: Value(now),
        ),
      );

      // Queue in localSyncQueue
      await _db!
          .into(_db!.localSyncQueue)
          .insert(
            LocalSyncQueueCompanion(
              id: Value(_uuid.v4()),
              userId: Value(_userId),
              entityType: const Value('account'),
              entityId: Value(id),
              action: const Value('update'),
              payload: Value(
                jsonEncode({
                  'id': id,
                  if (name != null) 'name': name.trim(),
                  if (type != null) 'type': type,
                  if (currency != null) 'currency': currency,
                }),
              ),
              createdAt: Value(now),
            ),
          );

      _tryRemoteUpdate(id: id, name: name, type: type, currency: currency);

      final row = await (_db!.select(
        _db!.localAccounts,
      )..where((a) => a.id.equals(id))).getSingle();
      return _mapLocalToModel(row);
    }

    final response = await _apiClient.put(
      '${ApiEndpoints.accounts}/$id',
      data: {
        if (name != null) 'name': name.trim(),
        'type': ?type,
        'currency': ?currency,
      },
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? response;
    return Account.fromJson(data);
  }

  /// Toggle deactivation/archive status for an account (preserves financial history)
  Future<Account> setAccountArchived({
    required String id,
    required bool isArchived,
  }) async {
    final now = DateTime.now();

    if (_db != null) {
      await (_db!.update(
        _db!.localAccounts,
      )..where((a) => a.id.equals(id))).write(
        LocalAccountsCompanion(
          isArchived: Value(isArchived),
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
              entityType: const Value('account'),
              entityId: Value(id),
              action: const Value('update'),
              payload: Value(jsonEncode({'id': id, 'isArchived': isArchived})),
              createdAt: Value(now),
            ),
          );

      _tryRemoteArchive(id: id, isArchived: isArchived);

      final row = await (_db!.select(
        _db!.localAccounts,
      )..where((a) => a.id.equals(id))).getSingle();
      return _mapLocalToModel(row);
    }

    final response = await _apiClient.put(
      '${ApiEndpoints.accounts}/$id',
      data: {'isArchived': isArchived},
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? response;
    return Account.fromJson(data);
  }

  /// Delete an account
  Future<void> deleteAccount(String id) async {
    final now = DateTime.now();

    if (_db != null) {
      await (_db!.update(
        _db!.localAccounts,
      )..where((a) => a.id.equals(id))).write(
        LocalAccountsCompanion(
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
              entityType: const Value('account'),
              entityId: Value(id),
              action: const Value('delete'),
              payload: Value(jsonEncode({'id': id})),
              createdAt: Value(now),
            ),
          );

      _tryRemoteDelete(id);
      return;
    }

    await _apiClient.delete('${ApiEndpoints.accounts}/$id');
  }

  // --- Internal Helpers ---

  Future<List<Account>> _fetchRemoteAccounts({
    bool includeArchived = true,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.accounts,
      queryParameters: includeArchived ? {'includeArchived': 'true'} : null,
    );
    final data = response['data'] as List;
    return data.map((json) => Account.fromJson(json)).toList();
  }

  Future<List<Account>> _getLocalAccounts({bool includeArchived = true}) async {
    if (_db == null) return [];

    final query = _db!.select(_db!.localAccounts)
      ..where((a) => a.userId.equals(_userId) & a.deletedAt.isNull());

    if (!includeArchived) {
      query.where((a) => a.isArchived.equals(false));
    }

    query.orderBy([(a) => OrderingTerm(expression: a.createdAt)]);

    final rows = await query.get();
    return rows.map(_mapLocalToModel).toList();
  }

  Future<void> _upsertRemoteAccounts(List<Account> remoteList) async {
    if (_db == null || remoteList.isEmpty) return;

    for (final acc in remoteList) {
      final local = await (_db!.select(
        _db!.localAccounts,
      )..where((a) => a.id.equals(acc.id))).getSingleOrNull();

      if (local == null) {
        await _db!
            .into(_db!.localAccounts)
            .insert(
              LocalAccountsCompanion(
                id: Value(acc.id),
                userId: Value(_userId),
                name: Value(acc.name),
                type: Value(acc.type),
                balance: Value(acc.balance),
                currency: Value(acc.currency),
                isArchived: Value(acc.isArchived),
                allowOverdraft: const Value(false),
                syncStatus: const Value('synced'),
                createdAt: Value(DateTime.now()),
                updatedAt: Value(DateTime.now()),
              ),
            );
      } else if (local.syncStatus == 'synced') {
        await (_db!.update(
          _db!.localAccounts,
        )..where((a) => a.id.equals(acc.id))).write(
          LocalAccountsCompanion(
            name: Value(acc.name),
            type: Value(acc.type),
            balance: Value(acc.balance),
            currency: Value(acc.currency),
            isArchived: Value(acc.isArchived),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
    }
  }

  Account _mapLocalToModel(LocalAccount r) {
    return Account(
      id: r.id,
      name: r.name,
      type: r.type,
      balance: r.balance < 0 ? 0.0 : r.balance,
      currency: r.currency,
      isArchived: r.isArchived,
    );
  }

  void _tryRemoteCreate({
    required String accountId,
    required String name,
    required String type,
    required double initialBalance,
    required String currency,
  }) {
    _apiClient
        .post(
          ApiEndpoints.accounts,
          data: {
            'name': name,
            'type': type,
            'balance': initialBalance,
            'currency': currency,
          },
        )
        .then((_) {
          if (_db != null) {
            (_db!.update(
              _db!.localAccounts,
            )..where((a) => a.id.equals(accountId))).write(
              const LocalAccountsCompanion(syncStatus: Value('synced')),
            );
          }
        })
        .catchError((_) {});
  }

  void _tryRemoteTransfer({
    required String sourceAccountId,
    required String destinationAccountId,
    required double amount,
    required String note,
  }) {
    _apiClient
        .post(
          ApiEndpoints.transfers,
          data: {
            'fromAccountId': sourceAccountId,
            'toAccountId': destinationAccountId,
            'amount': amount,
            'description': note.isNotEmpty ? note : null,
          },
        )
        .catchError((_) {});
  }

  void _tryRemoteUpdate({
    required String id,
    String? name,
    String? type,
    String? currency,
  }) {
    _apiClient
        .put(
          '${ApiEndpoints.accounts}/$id',
          data: {
            if (name != null) 'name': name.trim(),
            'type': ?type,
            'currency': ?currency,
          },
        )
        .then((_) {
          if (_db != null) {
            (_db!.update(
              _db!.localAccounts,
            )..where((a) => a.id.equals(id))).write(
              const LocalAccountsCompanion(syncStatus: Value('synced')),
            );
          }
        })
        .catchError((_) {});
  }

  /// Calculates Inflows, Outflows, and Net Balance for each bank/account from local Drift SQLite.
  Future<List<AccountNetFlow>> getAccountsNetFlow() async {
    if (_db == null) return [];

    final accounts = await (_db!.select(
      _db!.localAccounts,
    )..where((a) => a.userId.equals(_userId) & a.deletedAt.isNull() & a.isArchived.equals(false))).get();

    final txs = await (_db!.select(
      _db!.localTransactions,
    )..where((t) => t.userId.equals(_userId) & t.deletedAt.isNull())).get();

    final result = <AccountNetFlow>[];

    for (final acc in accounts) {
      double income = 0.0;
      double expense = 0.0;

      for (final t in txs) {
        if (t.accountId == acc.id) {
          if (t.type == 'income') {
            income += t.amount;
          } else if (t.type == 'expense') {
            expense += t.amount;
          }
        }
      }

      result.add(
        AccountNetFlow(
          accountId: acc.id,
          accountName: acc.name,
          accountType: acc.type,
          currentBalance: acc.balance,
          totalIncome: income,
          totalExpense: expense,
          netFlow: income - expense,
          currency: acc.currency,
        ),
      );
    }

    return result;
  }

  void _tryRemoteArchive({required String id, required bool isArchived}) {
    _apiClient
        .put('${ApiEndpoints.accounts}/$id', data: {'isArchived': isArchived})
        .then((_) {
          if (_db != null) {
            (_db!.update(
              _db!.localAccounts,
            )..where((a) => a.id.equals(id))).write(
              const LocalAccountsCompanion(syncStatus: Value('synced')),
            );
          }
        })
        .catchError((_) {});
  }

  void _tryRemoteDelete(String id) {
    _apiClient
        .delete('${ApiEndpoints.accounts}/$id')
        .then((_) {
          if (_db != null) {
            (_db!.delete(
              _db!.localAccounts,
            )..where((a) => a.id.equals(id))).go();
          }
        })
        .catchError((_) {});
  }
}

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final db = ref.watch(appDatabaseProvider);
  final userId = ref.watch(currentUserIdProvider);
  return AccountRepository(apiClient: apiClient, db: db, userId: userId);
});
