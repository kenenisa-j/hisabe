import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/core/database/app_database.dart';
import 'package:hisabe_mobile/core/network/api_client.dart';
import 'package:hisabe_mobile/core/storage/token_storage.dart';
import 'package:hisabe_mobile/features/accounts/data/account_repository.dart';
import 'package:hisabe_mobile/features/budgets/data/budget_repository.dart';
import 'package:hisabe_mobile/features/debts/data/debt_repository.dart';
import 'package:hisabe_mobile/features/debts/domain/models/debt.dart';
import 'package:hisabe_mobile/features/goals/data/savings_repository.dart';
import 'package:hisabe_mobile/features/reports/data/reports_repository.dart';
import 'package:hisabe_mobile/features/transactions/data/transaction_repository.dart';

class MockTokenStorage extends TokenStorage {
  @override
  Future<String?> getToken() async => 'test-offline-token';
}

/// Test Dio adapter that always fails network calls to simulate 100% offline mode
class OfflineDioAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException(
      requestOptions: options,
      error: 'Network connection is offline',
      type: DioExceptionType.connectionError,
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiClient createOfflineApiClient() {
  final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:3000/api/v1'));
  dio.httpClientAdapter = OfflineDioAdapter();
  return ApiClient(tokenStorage: MockTokenStorage(), dio: dio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ApiClient offlineApiClient;
  late TransactionRepository transactionRepo;
  late AccountRepository accountRepo;
  late BudgetRepository budgetRepo;
  late SavingsRepository savingsRepo;
  late DebtRepository debtRepo;
  late ReportsRepository reportsRepo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    offlineApiClient = createOfflineApiClient();
    const testUserId = 'test_user_offline_001';

    accountRepo = AccountRepository(
      apiClient: offlineApiClient,
      db: db,
      userId: testUserId,
    );
    transactionRepo = TransactionRepository(
      apiClient: offlineApiClient,
      db: db,
      userId: testUserId,
    );
    budgetRepo = BudgetRepository(
      apiClient: offlineApiClient,
      db: db,
      userId: testUserId,
    );
    savingsRepo = SavingsRepository(
      apiClient: offlineApiClient,
      db: db,
      userId: testUserId,
    );
    debtRepo = DebtRepository(
      apiClient: offlineApiClient,
      db: db,
      userId: testUserId,
    );
    reportsRepo = ReportsRepository(
      apiClient: offlineApiClient,
      db: db,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Offline-First Architecture — Phase 1 Verification', () {
    test('1. Create transaction offline, verify local DB, balance, and sync queue', () async {
      // Create initial local account with 1000 ETB
      final account = await accountRepo.createAccount(
        name: 'Telebirr Wallet',
        type: 'mobile_money',
        initialBalance: 1000.0,
      );
      expect(account.id, isNotEmpty);
      expect(account.balance, 1000.0);

      // Create an offline income transaction of 500 ETB
      final tx = await transactionRepo.createTransaction(
        amount: 500.0,
        type: 'income',
        accountId: account.id,
        category: 'Salary',
        date: DateTime.now(),
        note: 'Freelance pay',
      );

      expect(tx.id, isNotEmpty);
      expect(tx.amount, 500.0);

      // 1. Check localTransactions record
      final localTx = await (db.select(db.localTransactions)
            ..where((t) => t.id.equals(tx.id)))
          .getSingle();
      expect(localTx.amount, 500.0);
      expect(localTx.syncStatus, 'pending_create');
      expect(localTx.deletedAt, isNull);

      // 2. Check localAccounts balance updated atomically (1000 + 500 = 1500)
      final updatedAcc = await (db.select(db.localAccounts)
            ..where((a) => a.id.equals(account.id)))
          .getSingle();
      expect(updatedAcc.balance, 1500.0);

      // 3. Check localSyncQueue contains pending create outbox item
      final syncQueueItems = await (db.select(db.localSyncQueue)
            ..where((q) => q.entityId.equals(tx.id)))
          .get();
      expect(syncQueueItems, hasLength(1));
      expect(syncQueueItems.first.action, 'create');
      expect(syncQueueItems.first.entityType, 'transaction');
    });

    test('2. Edit transaction offline, verify balance adjustment and sync status', () async {
      final account = await accountRepo.createAccount(
        name: 'CBE Account',
        type: 'bank',
        initialBalance: 2000.0,
      );

      // Add expense of 400 ETB -> balance becomes 1600 ETB
      final tx = await transactionRepo.createTransaction(
        amount: 400.0,
        type: 'expense',
        accountId: account.id,
        category: 'Food',
        date: DateTime.now(),
        note: 'Lunch',
      );

      var accRow = await (db.select(db.localAccounts)..where((a) => a.id.equals(account.id))).getSingle();
      expect(accRow.balance, 1600.0);

      // Edit transaction offline: amount increased from 400 to 600 ETB
      final updatedTx = await transactionRepo.updateTransaction(
        transactionId: tx.id,
        amount: 600.0,
        type: 'expense',
        accountId: account.id,
        category: 'Food',
        date: DateTime.now(),
        note: 'Lunch with colleagues',
      );
      expect(updatedTx.amount, 600.0);

      // Verify transaction table has pending_update
      final localTx = await (db.select(db.localTransactions)..where((t) => t.id.equals(tx.id))).getSingle();
      expect(localTx.amount, 600.0);
      expect(localTx.syncStatus, 'pending_update');

      // Verify account balance updated by difference: 1600 - 200 = 1400 ETB
      accRow = await (db.select(db.localAccounts)..where((a) => a.id.equals(account.id))).getSingle();
      expect(accRow.balance, 1400.0);

      // Verify sync queue logged update
      final queueItems = await (db.select(db.localSyncQueue)
            ..where((q) => q.entityId.equals(tx.id))
            ..where((q) => q.action.equals('update')))
          .get();
      expect(queueItems, isNotEmpty);
    });

    test('3. Delete transaction offline, verify soft delete and balance reversal', () async {
      final account = await accountRepo.createAccount(
        name: 'Dashen Account',
        type: 'bank',
        initialBalance: 5000.0,
      );

      // Expense of 1200 ETB -> balance = 3800 ETB
      final tx = await transactionRepo.createTransaction(
        amount: 1200.0,
        type: 'expense',
        accountId: account.id,
        category: 'Shopping',
        date: DateTime.now(),
      );

      var accRow = await (db.select(db.localAccounts)..where((a) => a.id.equals(account.id))).getSingle();
      expect(accRow.balance, 3800.0);

      // Delete transaction offline
      await transactionRepo.deleteTransaction(tx.id);

      // Verify soft delete in localTransactions
      final localTx = await (db.select(db.localTransactions)..where((t) => t.id.equals(tx.id))).getSingle();
      expect(localTx.deletedAt, isNotNull);
      expect(localTx.syncStatus, 'pending_delete');

      // Verify account balance reversed back to 5000 ETB
      accRow = await (db.select(db.localAccounts)..where((a) => a.id.equals(account.id))).getSingle();
      expect(accRow.balance, 5000.0);

      // Verify getTransactions excludes deleted items
      final list = await transactionRepo.getTransactions(accountId: account.id);
      expect(list.any((t) => t.id == tx.id), isFalse);

      // Verify sync queue logged delete
      final queueItems = await (db.select(db.localSyncQueue)
            ..where((q) => q.entityId.equals(tx.id))
            ..where((q) => q.action.equals('delete')))
          .get();
      expect(queueItems, isNotEmpty);
    });

    test('4. Create and update budget offline, verify dynamic spent calculation from transactions', () async {
      // Create monthly budget for 'Groceries' with 3000 ETB limit
      final budget = await budgetRepo.createBudget(
        category: 'Groceries',
        limit: 3000.0,
      );
      expect(budget.id, isNotEmpty);
      expect(budget.limit, 3000.0);
      expect(budget.spent, 0.0);

      // Create an account and add 2 expense transactions for 'Groceries'
      final account = await accountRepo.createAccount(
        name: 'Cash',
        type: 'cash',
        initialBalance: 5000.0,
      );

      await transactionRepo.createTransaction(
        amount: 450.0,
        type: 'expense',
        accountId: account.id,
        category: 'Groceries',
        date: DateTime.now(),
      );

      await transactionRepo.createTransaction(
        amount: 350.0,
        type: 'expense',
        accountId: account.id,
        category: 'Groceries',
        date: DateTime.now(),
      );

      // Query budgets: spent should be dynamically calculated from local transactions (450 + 350 = 800)
      final budgets = await budgetRepo.getBudgets();
      final groceryBudget = budgets.firstWhere((b) => b.category == 'Groceries');
      expect(groceryBudget.limit, 3000.0);
      expect(groceryBudget.spent, 800.0);
      expect(groceryBudget.remaining, 2200.0);

      // Update budget limit to 4000 ETB
      final updated = await budgetRepo.updateBudget(
        budgetId: budget.id,
        category: 'Groceries',
        limit: 4000.0,
      );
      expect(updated.limit, 4000.0);
      expect(updated.spent, 800.0);
    });

    test('5. Create savings goal and add contribution offline with balance deduction', () async {
      final account = await accountRepo.createAccount(
        name: 'Emergency Fund Account',
        type: 'bank',
        initialBalance: 20000.0,
      );

      // Create goal for 100,000 ETB
      final goal = await savingsRepo.createSavingsGoal(
        title: 'Down Payment',
        targetAmount: 100000.0,
      );
      expect(goal.id, isNotEmpty);
      expect(goal.currentAmount, 0.0);

      // Contribute 15000 ETB offline
      final updatedGoal = await savingsRepo.contributeToGoal(
        goalId: goal.id,
        accountId: account.id,
        amount: 15000.0,
        note: 'Monthly allocation',
      );

      expect(updatedGoal.currentAmount, 15000.0);

      // Account balance should be decreased: 20000 - 15000 = 5000 ETB
      final accRow = await (db.select(db.localAccounts)..where((a) => a.id.equals(account.id))).getSingle();
      expect(accRow.balance, 5000.0);

      // Local contribution record must exist
      final contribs = await (db.select(db.localSavingsContributions)
            ..where((c) => c.goalId.equals(goal.id)))
          .get();
      expect(contribs, hasLength(1));
      expect(contribs.first.amount, 15000.0);

      // Verify sync queue logged contribution
      final queueItems = await (db.select(db.localSyncQueue)
            ..where((q) => q.entityType.equals('savings_contribution')))
          .get();
      expect(queueItems, hasLength(1));
    });

    test('6 & 7. Persistence across restart (close and reopen database on same file)', () async {
      final tempDir = await Directory.systemTemp.createTemp('hisabe_offline_test_');
      final dbFile = File('${tempDir.path}/test_persistence.sqlite');

      // Stage 1: Open first DB instance, write records, then close
      final db1 = AppDatabase.forTesting(NativeDatabase(dbFile));
      final accRepo1 = AccountRepository(apiClient: offlineApiClient, db: db1);
      final txRepo1 = TransactionRepository(apiClient: offlineApiClient, db: db1);
      final budgetRepo1 = BudgetRepository(apiClient: offlineApiClient, db: db1);
      final savingsRepo1 = SavingsRepository(apiClient: offlineApiClient, db: db1);

      final acc = await accRepo1.createAccount(
        name: 'Persistent Bank',
        type: 'bank',
        initialBalance: 12500.0,
      );

      final tx = await txRepo1.createTransaction(
        amount: 1500.0,
        type: 'income',
        accountId: acc.id,
        category: 'Consulting',
        date: DateTime.now(),
      );

      final budget = await budgetRepo1.createBudget(
        category: 'Utilities',
        limit: 2500.0,
      );

      final goal = await savingsRepo1.createSavingsGoal(
        title: 'Vacation',
        targetAmount: 30000.0,
      );

      // Simulate app kill / restart
      await db1.close();

      // Stage 2: Open second DB instance on the same file
      final db2 = AppDatabase.forTesting(NativeDatabase(dbFile));
      final accRepo2 = AccountRepository(apiClient: offlineApiClient, db: db2);
      final txRepo2 = TransactionRepository(apiClient: offlineApiClient, db: db2);
      final budgetRepo2 = BudgetRepository(apiClient: offlineApiClient, db: db2);
      final savingsRepo2 = SavingsRepository(apiClient: offlineApiClient, db: db2);

      // Confirm accounts survived
      final accounts = await accRepo2.getAccounts();
      expect(accounts.any((a) => a.id == acc.id), isTrue);
      final retrievedAcc = accounts.firstWhere((a) => a.id == acc.id);
      expect(retrievedAcc.balance, 14000.0); // 12500 + 1500

      // Confirm transactions survived
      final transactions = await txRepo2.getTransactions();
      expect(transactions.any((t) => t.id == tx.id), isTrue);

      // Confirm budgets survived
      final budgets = await budgetRepo2.getBudgets();
      expect(budgets.any((b) => b.id == budget.id), isTrue);

      // Confirm savings goals survived
      final goals = await savingsRepo2.getSavingsGoals();
      expect(goals.any((g) => g.id == goal.id), isTrue);

      await db2.close();
      await tempDir.delete(recursive: true);
    });

    test('8. Offline dashboard and reports calculations', () async {
      // Populate accounts
      final acc1 = await accountRepo.createAccount(
        name: 'Account 1',
        type: 'bank',
        initialBalance: 10000.0,
      );
      final acc2 = await accountRepo.createAccount(
        name: 'Account 2',
        type: 'cash',
        initialBalance: 5000.0,
      );

      // Add income: 8000 ETB
      await transactionRepo.createTransaction(
        amount: 8000.0,
        type: 'income',
        accountId: acc1.id,
        category: 'Business',
        date: DateTime.now(),
      );

      // Add expense 1: 3000 ETB for 'Rent'
      await transactionRepo.createTransaction(
        amount: 3000.0,
        type: 'expense',
        accountId: acc1.id,
        category: 'Rent',
        date: DateTime.now(),
      );

      // Add expense 2: 1000 ETB for 'Food'
      await transactionRepo.createTransaction(
        amount: 1000.0,
        type: 'expense',
        accountId: acc2.id,
        category: 'Food',
        date: DateTime.now(),
      );

      // Add savings goal with 6000 ETB
      final goal = await savingsRepo.createSavingsGoal(
        title: 'House',
        targetAmount: 50000.0,
      );
      await savingsRepo.contributeToGoal(
        goalId: goal.id,
        accountId: acc1.id,
        amount: 6000.0,
      );

      // Test Dashboard calculation
      final summary = await accountRepo.calculateLocalFinancialSummary('this_month');
      // Total Balance: (10000 + 8000 - 3000 - 6000) + (5000 - 1000) = 9000 + 4000 = 13000 ETB
      expect(summary['totalBalance'], 13000.0);
      // Total Income: 8000 ETB
      expect(summary['totalIncome'], 8000.0);
      // Total Expense: 3000 (Rent) + 1000 (Food) + 6000 (Savings Contribution) = 10000 ETB
      expect(summary['totalExpense'], 10000.0);
      // Total Savings: 6000 ETB
      expect(summary['totalSavings'], 6000.0);

      // Test Reports calculation
      final report = await reportsRepo.getFinancialReport(period: 'this_month');
      expect(report.totalIncome, 8000.0);
      expect(report.totalExpense, 10000.0);
      expect(report.netSavings, -2000.0);

      // Category breakdown
      expect(report.categoryBreakdown, isNotEmpty);
      final rentItem = report.categoryBreakdown.firstWhere((c) => c.category == 'Rent');
      expect(rentItem.amount, 3000.0);
      expect(rentItem.percentage, closeTo(0.30, 0.01)); // 3000 / 10000 = 30%
    });

    test('9. Debt management and offline repayment', () async {
      final account = await accountRepo.createAccount(
        name: 'Wallet',
        type: 'mobile_money',
        initialBalance: 3000.0,
      );

      // Create debt: I owe 1000 ETB to 'Abebe'
      final debt = await debtRepo.createDebt(
        personName: 'Abebe',
        amount: 1000.0,
        type: DebtType.iOwe,
        accountId: account.id,
      );
      expect(debt.isSettled, isFalse);
      expect(debt.paidAmount, 0.0);

      // Partial repayment of 400 ETB
      final partial = await debtRepo.repayDebt(
        debtId: debt.id,
        accountId: account.id,
        amount: 400.0,
      );
      expect(partial.paidAmount, 400.0);
      expect(partial.isSettled, isFalse);

      // Account balance reduced: 3000 - 400 = 2600 ETB
      var accRow = await (db.select(db.localAccounts)..where((a) => a.id.equals(account.id))).getSingle();
      expect(accRow.balance, 2600.0);

      // Final repayment of remaining 600 ETB
      final full = await debtRepo.repayDebt(
        debtId: debt.id,
        accountId: account.id,
        amount: 600.0,
      );
      expect(full.paidAmount, 1000.0);
      expect(full.isSettled, isTrue);

      accRow = await (db.select(db.localAccounts)..where((a) => a.id.equals(account.id))).getSingle();
      expect(accRow.balance, 2000.0);
    });

    test('10. Inter-account transfer offline', () async {
      final accA = await accountRepo.createAccount(
        name: 'Account A',
        type: 'bank',
        initialBalance: 1000.0,
      );
      final accB = await accountRepo.createAccount(
        name: 'Account B',
        type: 'bank',
        initialBalance: 500.0,
      );

      // Transfer 300 ETB from A to B
      await accountRepo.transferFunds(
        sourceAccountId: accA.id,
        destinationAccountId: accB.id,
        amount: 300.0,
        note: 'Internal reallocation',
      );

      // Check balances: A has 700, B has 800
      final rowA = await (db.select(db.localAccounts)..where((a) => a.id.equals(accA.id))).getSingle();
      final rowB = await (db.select(db.localAccounts)..where((a) => a.id.equals(accB.id))).getSingle();
      expect(rowA.balance, 700.0);
      expect(rowB.balance, 800.0);

      // Transfer transaction created
      final txs = await (db.select(db.localTransactions)
            ..where((t) => t.type.equals('transfer')))
          .get();
      expect(txs, hasLength(1));
      expect(txs.first.amount, 300.0);
      expect(txs.first.accountId, accA.id);
      expect(txs.first.destinationAccountId, accB.id);
    });
  });
}
