import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../reminders/data/reminder_repository.dart';
import '../domain/models/debt.dart';

class DebtRepository {
  final ApiClient _apiClient;
  final AppDatabase? _db;
  final String _userId;
  static const Uuid _uuid = Uuid();

  DebtRepository({
    required ApiClient apiClient,
    AppDatabase? db,
    String userId = 'local_user',
  }) : _apiClient = apiClient,
       _db = db,
       _userId = userId;

  /// Fetch all active and settled debts. Reads from local Drift DB first and syncs with remote.
  Future<List<Debt>> getDebts() async {
    try {
      if (_db != null) {
        List<Debt> local;
        try {
          local = await _getLocalDebts();
        } catch (_) {
          local = [];
        }

        // Speculative background sync without blocking local UI
        _fetchRemoteDebts()
            .then((remote) => _upsertRemoteDebts(remote))
            .catchError((_) {});

        if (local.isNotEmpty) return local;

        // Local DB empty — return local immediately and sync speculatively in background
        _fetchRemoteDebts()
            .then((remote) => _upsertRemoteDebts(remote))
            .catchError((_) {});
        return local;
      }

      // No local DB — try remote, fall back to empty
      try {
        return await _fetchRemoteDebts().timeout(const Duration(seconds: 4));
      } catch (_) {
        return [];
      }
    } catch (_) {
      return [];
    }
  }

  /// Record a new debt liability or receivable
  Future<Debt> createDebt({
    required String personName,
    required double amount,
    required DebtType type,
    String? accountId,
    DateTime? dueDate,
    String? note,
    String currency = 'ETB',
  }) async {
    final debtId = _uuid.v4();
    final now = DateTime.now();
    final cleanNote = (note != null && note.trim().isNotEmpty)
        ? note.trim()
        : null;

    final localDebt = Debt(
      id: debtId,
      personName: personName.trim(),
      amount: amount,
      paidAmount: 0.0,
      type: type,
      dueDate: dueDate,
      currency: currency,
      note: cleanNote,
      isSettled: false,
    );

    if (_db != null) {
      await _db!
          .into(_db!.localDebts)
          .insert(
            LocalDebtsCompanion(
              id: Value(debtId),
              userId: Value(_userId),
              accountId: Value(accountId),
              personName: Value(personName.trim()),
              type: Value(type.value),
              amount: Value(amount),
              paidAmount: const Value(0.0),
              currency: Value(currency),
              dueDate: Value(dueDate),
              status: const Value('unsettled'),
              note: Value(cleanNote),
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
              entityType: const Value('debt'),
              entityId: Value(debtId),
              action: const Value('create'),
              payload: Value(
                jsonEncode({
                  'id': debtId,
                  'personName': personName.trim(),
                  'amount': amount,
                  'type': type.value,
                  if (accountId != null && accountId.isNotEmpty)
                    'accountId': accountId,
                  if (dueDate != null) 'dueDate': dueDate.toIso8601String(),
                  if (cleanNote != null) 'note': cleanNote,
                  'currency': currency,
                }),
              ),
              createdAt: Value(now),
            ),
          );

      _tryRemoteCreate(
        debtId: debtId,
        personName: personName.trim(),
        amount: amount,
        type: type,
        accountId: accountId,
        dueDate: dueDate,
        note: cleanNote,
        currency: currency,
      );

      // Phase 3: Automatically schedule reminder for debt due date
      if (dueDate != null) {
        ReminderRepository(db: _db, userId: _userId).syncDebtReminder(localDebt);
      }

      return localDebt;
    }

    final response = await _apiClient.post(
      ApiEndpoints.debts,
      data: {
        'personName': personName.trim(),
        'amount': amount,
        'type': type.value,
        if (accountId != null && accountId.isNotEmpty) 'accountId': accountId,
        if (dueDate != null) 'dueDate': dueDate.toIso8601String(),
        if (cleanNote != null) 'note': cleanNote,
        'currency': currency,
      },
    );

    final data = (response['data'] as Map<String, dynamic>?) ?? response;
    return Debt.fromJson(data);
  }

  /// Record a partial or full repayment toward a debt liability or receivable
  Future<Debt> repayDebt({
    required String debtId,
    required String accountId,
    required double amount,
    String? note,
  }) async {
    final now = DateTime.now();

    if (_db != null) {
      final existingDebt = await (_db!.select(
        _db!.localDebts,
      )..where((d) => d.id.equals(debtId))).getSingleOrNull();

      double newPaid = amount;
      bool isSettled = false;

      if (existingDebt != null) {
        newPaid = existingDebt.paidAmount + amount;
        isSettled = newPaid >= existingDebt.amount;

        await (_db!.update(
          _db!.localDebts,
        )..where((d) => d.id.equals(debtId))).write(
          LocalDebtsCompanion(
            paidAmount: Value(newPaid),
            status: Value(isSettled ? 'settled' : 'unsettled'),
            syncStatus: const Value('pending_update'),
            updatedAt: Value(now),
          ),
        );

        // Adjust account balance
        final acc = await (_db!.select(
          _db!.localAccounts,
        )..where((a) => a.id.equals(accountId))).getSingleOrNull();

        if (acc != null) {
          double newAccBalance = acc.balance;
          if (existingDebt.type == 'i_owe') {
            // We paid back our debt -> balance decreases
            newAccBalance -= amount;
          } else {
            // They paid back to us -> balance increases
            newAccBalance += amount;
          }

          await (_db!.update(
            _db!.localAccounts,
          )..where((a) => a.id.equals(accountId))).write(
            LocalAccountsCompanion(
              balance: Value(newAccBalance),
              updatedAt: Value(now),
            ),
          );
        }

        // Record a transaction row
        final txId = _uuid.v4();
        final txType = existingDebt.type == 'i_owe' ? 'expense' : 'income';
        await _db!
            .into(_db!.localTransactions)
            .insert(
              LocalTransactionsCompanion(
                id: Value(txId),
                userId: Value(_userId),
                accountId: Value(accountId),
                categoryName: const Value('Debt Repayment'),
                amount: Value(amount),
                type: Value(txType),
                currency: const Value('ETB'),
                note: Value(note ?? 'Repayment for ${existingDebt.personName}'),
                transactionDate: Value(now),
                syncStatus: const Value('pending_create'),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      }

      // Queue in sync queue
      await _db!
          .into(_db!.localSyncQueue)
          .insert(
            LocalSyncQueueCompanion(
              id: Value(_uuid.v4()),
              userId: Value(_userId),
              entityType: const Value('debt_repayment'),
              entityId: Value(debtId),
              action: const Value('create'),
              payload: Value(
                jsonEncode({
                  'debtId': debtId,
                  'accountId': accountId,
                  'amount': amount,
                  if (note != null && note.trim().isNotEmpty)
                    'note': note.trim(),
                }),
              ),
              createdAt: Value(now),
            ),
          );

      _tryRemoteRepay(
        debtId: debtId,
        accountId: accountId,
        amount: amount,
        note: note,
      );

      // Phase 3: Cancel linked reminder if debt is fully settled
      if (isSettled) {
        ReminderRepository(db: _db, userId: _userId).cancelLinkedReminders(debtId);
      }

      return Debt(
        id: debtId,
        personName: existingDebt?.personName ?? '',
        amount: existingDebt?.amount ?? 0.0,
        paidAmount: newPaid,
        type: DebtType.fromString(existingDebt?.type ?? 'i_owe'),
        dueDate: existingDebt?.dueDate,
        currency: existingDebt?.currency ?? 'ETB',
        note: existingDebt?.note,
        isSettled: isSettled,
      );
    }

    final response = await _apiClient.post(
      '${ApiEndpoints.debts}/$debtId/repay',
      data: {
        'accountId': accountId,
        'amount': amount,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );

    final data = (response['data'] as Map<String, dynamic>?) ?? response;
    return Debt.fromJson(data);
  }

  /// Delete a debt record
  Future<void> deleteDebt(String debtId) async {
    final now = DateTime.now();

    if (_db != null) {
      await (_db!.update(
        _db!.localDebts,
      )..where((d) => d.id.equals(debtId))).write(
        LocalDebtsCompanion(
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
              entityType: const Value('debt'),
              entityId: Value(debtId),
              action: const Value('delete'),
              payload: Value(jsonEncode({'id': debtId})),
              createdAt: Value(now),
            ),
          );

      _tryRemoteDelete(debtId);

      // Phase 3: Cancel linked reminder when debt is deleted
      ReminderRepository(db: _db, userId: _userId).cancelLinkedReminders(debtId);
      return;
    }

    await _apiClient.delete('${ApiEndpoints.debts}/$debtId');
  }

  // --- Internal Helpers ---

  Future<List<Debt>> _fetchRemoteDebts() async {
    final response = await _apiClient.get(ApiEndpoints.debts);
    final data = response['data'] as List? ?? response as List? ?? [];
    return data.map((json) => Debt.fromJson(json)).toList();
  }

  Future<List<Debt>> _getLocalDebts() async {
    if (_db == null) return [];

    final rows = await (_db!.select(
      _db!.localDebts,
    )..where((d) => d.deletedAt.isNull())).get();

    return rows.map(_mapLocalToModel).toList();
  }

  Future<void> _upsertRemoteDebts(List<Debt> remoteList) async {
    if (_db == null || remoteList.isEmpty) return;
    final now = DateTime.now();

    for (final d in remoteList) {
      final local = await (_db!.select(
        _db!.localDebts,
      )..where((row) => row.id.equals(d.id))).getSingleOrNull();

      if (local == null) {
        await _db!
            .into(_db!.localDebts)
            .insert(
              LocalDebtsCompanion(
                id: Value(d.id),
                userId: Value(_userId),
                personName: Value(d.personName),
                type: Value(d.type.value),
                amount: Value(d.amount),
                paidAmount: Value(d.paidAmount),
                currency: Value(d.currency),
                dueDate: Value(d.dueDate),
                status: Value(d.isSettled ? 'settled' : 'unsettled'),
                note: Value(d.note),
                syncStatus: const Value('synced'),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      } else if (local.syncStatus == 'synced') {
        await (_db!.update(
          _db!.localDebts,
        )..where((row) => row.id.equals(d.id))).write(
          LocalDebtsCompanion(
            personName: Value(d.personName),
            type: Value(d.type.value),
            amount: Value(d.amount),
            paidAmount: Value(d.paidAmount),
            status: Value(d.isSettled ? 'settled' : 'unsettled'),
            dueDate: Value(d.dueDate),
            note: Value(d.note),
            updatedAt: Value(now),
          ),
        );
      }
    }
  }

  Debt _mapLocalToModel(LocalDebt r) {
    return Debt(
      id: r.id,
      personName: r.personName,
      amount: r.amount,
      paidAmount: r.paidAmount,
      type: DebtType.fromString(r.type),
      dueDate: r.dueDate,
      currency: r.currency,
      note: r.note,
      isSettled: r.status == 'settled' || r.paidAmount >= r.amount,
    );
  }

  void _tryRemoteCreate({
    required String debtId,
    required String personName,
    required double amount,
    required DebtType type,
    String? accountId,
    DateTime? dueDate,
    String? note,
    required String currency,
  }) {
    _apiClient
        .post(
          ApiEndpoints.debts,
          data: {
            'personName': personName,
            'amount': amount,
            'type': type.value,
            if (accountId != null && accountId.isNotEmpty)
              'accountId': accountId,
            if (dueDate != null) 'dueDate': dueDate.toIso8601String(),
            if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
            'currency': currency,
          },
        )
        .then((_) {
          if (_db != null) {
            (_db!.update(_db!.localDebts)..where((d) => d.id.equals(debtId)))
                .write(const LocalDebtsCompanion(syncStatus: Value('synced')));
          }
        })
        .catchError((_) {});
  }

  void _tryRemoteRepay({
    required String debtId,
    required String accountId,
    required double amount,
    String? note,
  }) {
    _apiClient
        .post(
          '${ApiEndpoints.debts}/$debtId/repay',
          data: {
            'accountId': accountId,
            'amount': amount,
            if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          },
        )
        .catchError((_) {});
  }

  void _tryRemoteDelete(String debtId) {
    _apiClient
        .delete('${ApiEndpoints.debts}/$debtId')
        .then((_) {
          if (_db != null) {
            (_db!.delete(
              _db!.localDebts,
            )..where((d) => d.id.equals(debtId))).go();
          }
        })
        .catchError((_) {});
  }
}

final debtRepositoryProvider = Provider<DebtRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final db = ref.watch(appDatabaseProvider);
  final userId = ref.watch(currentUserIdProvider);
  return DebtRepository(apiClient: apiClient, db: db, userId: userId);
});

final debtsProvider = FutureProvider.autoDispose<List<Debt>>((ref) async {
  final repository = ref.watch(debtRepositoryProvider);
  try {
    return await repository.getDebts();
  } catch (_) {
    return [];
  }
});
