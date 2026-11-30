import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/core/database/app_database.dart';
import 'package:hisabe_mobile/core/network/api_client.dart';
import 'package:hisabe_mobile/core/storage/token_storage.dart';
import 'package:hisabe_mobile/core/sync/sync_engine.dart';
import 'package:hisabe_mobile/features/accounts/data/account_repository.dart';
import 'package:hisabe_mobile/features/budgets/data/budget_repository.dart';
import 'package:hisabe_mobile/features/transactions/data/transaction_repository.dart';

class MockTokenStorage extends TokenStorage {
  String? token = 'valid-firebase-token';
  final Map<String, String> _extra = {};

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> saveToken(String t) async {
    token = t;
  }

  @override
  Future<void> write(String key, String value) async {
    _extra[key] = value;
  }

  @override
  Future<String?> read(String key) async => _extra[key];

  @override
  Future<void> delete(String key) async => _extra.remove(key);

  @override
  Future<void> deleteToken() async {
    token = null;
  }
}

class FakeBackendAdapter implements HttpClientAdapter {
  final List<Map<String, dynamic>> receivedPushes = [];
  Map<String, dynamic> pullResponseData = {};
  Map<String, dynamic> pullTombstones = {};
  bool simulate401 = false;
  bool simulateOffline = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (simulateOffline) {
      throw DioException(
        requestOptions: options,
        error: 'No internet connection',
        type: DioExceptionType.connectionError,
      );
    }

    if (simulate401) {
      return ResponseBody.fromString(
        jsonEncode({'success': false, 'error': 'Unauthorized: Token expired'}),
        401,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    // Handle POST /sync/push
    if (options.path.endsWith('/sync/push')) {
      final body = options.data is String ? jsonDecode(options.data) : options.data;
      final ops = (body['operations'] as List?) ?? [];
      final results = [];

      for (final op in ops) {
        receivedPushes.add(op as Map<String, dynamic>);
        results.add({
          'operationId': op['operationId'],
          'entityId': op['entityId'],
          'status': 'applied',
          'serverUpdatedAt': DateTime.now().toIso8601String(),
        });
      }

      return ResponseBody.fromString(
        jsonEncode({
          'success': true,
          'processedCount': results.length,
          'failedCount': 0,
          'results': results,
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    // Handle GET /sync/pull
    if (options.path.endsWith('/sync/pull')) {
      return ResponseBody.fromString(
        jsonEncode({
          'success': true,
          'syncTimestamp': DateTime.now().toIso8601String(),
          'hasMore': false,
          'data': pullResponseData,
          'tombstones': pullTombstones,
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    return ResponseBody.fromString(jsonEncode({'success': true}), 200);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late MockTokenStorage tokenStorage;
  late FakeBackendAdapter fakeBackend;
  late ApiClient apiClient;
  late SyncEngine syncEngine;
  late AccountRepository accountRepo;
  late TransactionRepository transactionRepo;
  late BudgetRepository budgetRepo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    tokenStorage = MockTokenStorage();
    fakeBackend = FakeBackendAdapter();

    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api/v1'));
    dio.httpClientAdapter = fakeBackend;
    apiClient = ApiClient(tokenStorage: tokenStorage, dio: dio);

    syncEngine = SyncEngine(
      apiClient: apiClient,
      db: db,
      tokenStorage: tokenStorage,
    );

    accountRepo = AccountRepository(apiClient: apiClient, db: db, userId: 'usr_phase2_001');
    transactionRepo = TransactionRepository(apiClient: apiClient, db: db, userId: 'usr_phase2_001');
    budgetRepo = BudgetRepository(apiClient: apiClient, db: db, userId: 'usr_phase2_001');
  });

  tearDown(() async {
    await db.close();
  });

  group('Phase 2 — SyncEngine Protocol Verification', () {
    test('1. Create transaction offline and push: uploaded exactly once and marked synced', () async {
      // 1. Create account offline
      final acc = await accountRepo.createAccount(
        name: 'Main Wallet',
        type: 'mobile_money',
        initialBalance: 1000.0,
      );

      // 2. Create transaction offline
      final tx = await transactionRepo.createTransaction(
        amount: 350.0,
        type: 'expense',
        accountId: acc.id,
        category: 'Food',
        date: DateTime.now(),
        note: 'Burger & drink',
      );

      // Verify pending outbox items exist
      final initialPending = await syncEngine.getPendingOperationsCount();
      expect(initialPending, greaterThanOrEqualTo(2)); // 1 for account, 1 for tx

      // Verify transaction is pending_create
      var localTx = await (db.select(db.localTransactions)..where((t) => t.id.equals(tx.id))).getSingle();
      expect(localTx.syncStatus, 'pending_create');

      // 3. Trigger sync push
      final pushResult = await syncEngine.pushLocalChanges();
      expect(pushResult.isSuccess, isTrue);
      expect(pushResult.appliedCount, greaterThanOrEqualTo(2));

      // 4. Confirm it was delivered to backend
      expect(fakeBackend.receivedPushes.any((p) => p['entityId'] == tx.id), isTrue);

      // 5. Confirm local entity marked as synced
      localTx = await (db.select(db.localTransactions)..where((t) => t.id.equals(tx.id))).getSingle();
      expect(localTx.syncStatus, 'synced');

      // 6. Confirm outbox is now empty
      final remainingPending = await syncEngine.getPendingOperationsCount();
      expect(remainingPending, 0);
    });

    test('2. Pull server changes made on web and update local Drift database', () async {
      final remoteAccountId = '00000000-0000-4000-a000-000000000099';
      final remoteTxId = '00000000-0000-4000-a000-000000000088';
      final remoteBudgetId = '00000000-0000-4000-a000-000000000077';

      // Simulate changes created on web
      fakeBackend.pullResponseData = {
        'accounts': [
          {
            'id': remoteAccountId,
            'userId': 'usr_phase2_001',
            'name': 'Web Created Bank',
            'type': 'bank',
            'balance': 25000.0,
            'currency': 'ETB',
            'isArchived': false,
          }
        ],
        'transactions': [
          {
            'id': remoteTxId,
            'accountId': remoteAccountId,
            'categoryName': 'Consulting Income',
            'type': 'income',
            'amount': 5000.0,
            'currency': 'ETB',
            'transactionDate': DateTime.now().toIso8601String(),
          }
        ],
        'budgets': [
          {
            'id': remoteBudgetId,
            'category': 'Entertainment',
            'limit': 4500.0,
            'month': DateTime.now().month,
            'year': DateTime.now().year,
          }
        ],
      };

      // Run pull
      final pullResult = await syncEngine.pullRemoteChanges();
      expect(pullResult.isSuccess, isTrue);
      expect(pullResult.pulledCount, 3);

      // Confirm accounts updated locally
      final accounts = await accountRepo.getAccounts();
      expect(accounts.any((a) => a.id == remoteAccountId), isTrue);
      expect(accounts.firstWhere((a) => a.id == remoteAccountId).balance, 25000.0);

      // Confirm transactions updated locally
      final transactions = await transactionRepo.getTransactions();
      expect(transactions.any((t) => t.id == remoteTxId), isTrue);

      // Confirm budgets updated locally
      final budgets = await budgetRepo.getBudgets();
      expect(budgets.any((b) => b.id == remoteBudgetId), isTrue);
      expect(budgets.firstWhere((b) => b.id == remoteBudgetId).limit, 4500.0);
    });

    test('3. Tombstones: Delete on web soft-deletes on mobile', () async {
      // Create local transaction
      final acc = await accountRepo.createAccount(name: 'Test Acc', type: 'cash', initialBalance: 1000.0);
      final tx = await transactionRepo.createTransaction(
        amount: 100.0,
        type: 'expense',
        accountId: acc.id,
        category: 'Food',
        date: DateTime.now(),
      );

      // Mark it as synced initially
      await (db.update(db.localTransactions)..where((t) => t.id.equals(tx.id))).write(
        const LocalTransactionsCompanion(syncStatus: Value('synced')),
      );

      // Server indicates tx was deleted on web
      fakeBackend.pullTombstones = {
        'transactions': [tx.id],
      };

      await syncEngine.pullRemoteChanges();

      // Verify soft-deleted locally
      final localTx = await (db.select(db.localTransactions)..where((t) => t.id.equals(tx.id))).getSingle();
      expect(localTx.deletedAt, isNotNull);
      expect(localTx.syncStatus, 'synced');
    });

    test('4. Conflict protection: Do not overwrite pending local edits with older remote data', () async {
      final acc = await accountRepo.createAccount(name: 'Account', type: 'bank', initialBalance: 5000.0);

      final tx = await transactionRepo.createTransaction(
        amount: 800.0,
        type: 'expense',
        accountId: acc.id,
        category: 'Shopping',
        date: DateTime.now(),
      );

      // Local transaction is pending_create / pending edit (amount = 800)
      // Server tries to send an older or stale version with amount = 200
      fakeBackend.pullResponseData = {
        'transactions': [
          {
            'id': tx.id,
            'accountId': acc.id,
            'categoryName': 'Shopping',
            'type': 'expense',
            'amount': 200.0,
            'currency': 'ETB',
            'transactionDate': DateTime.now().toIso8601String(),
          }
        ],
      };

      await syncEngine.pullRemoteChanges();

      // Confirm local amount remains 800.0 because of active local pending mutation
      final localTx = await (db.select(db.localTransactions)..where((t) => t.id.equals(tx.id))).getSingle();
      expect(localTx.amount, 800.0);
      expect(localTx.syncStatus, 'pending_create');
    });

    test('5. Expired authentication: handles 401 gracefully without crashing', () async {
      await accountRepo.createAccount(name: 'Bank', type: 'bank', initialBalance: 100.0);

      fakeBackend.simulate401 = true;

      final result = await syncEngine.pushLocalChanges();
      expect(result.isSuccess, isFalse);
      expect(result.error, contains('Unauthorized'));

      // Queue items preserved for retry once user re-authenticates
      final pending = await syncEngine.getPendingOperationsCount();
      expect(pending, greaterThanOrEqualTo(1));
    });
  });
}
