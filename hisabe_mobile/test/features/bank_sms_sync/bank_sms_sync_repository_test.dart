import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/data/bank_sms_sync_repository.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/registered_bank_account.dart';
import 'package:hisabe_mobile/features/transactions/data/transaction_repository.dart';
import 'package:hisabe_mobile/features/transactions/domain/models/transaction.dart';

// Test fake for TransactionRepository
class FakeTransactionRepository implements TransactionRepository {
  final List<Map<String, dynamic>> recorded = [];

  @override
  Future<TransactionModel> createTransaction({
    required double amount,
    required String type,
    required String accountId,
    required String category,
    required DateTime date,
    String? note,
  }) async {
    recorded.add({
      'amount': amount,
      'type': type,
      'accountId': accountId,
      'category': category,
      'date': date,
      'note': note,
    });

    return TransactionModel(
      id: 'tx_mock_${recorded.length}',
      amount: amount,
      type: TransactionType.fromString(type),
      category: category,
      note: note,
      date: date,
      accountId: accountId,
      currency: 'ETB',
    );
  }

  @override
  Future<void> deleteTransaction(String transactionId) async {}

  @override
  Future<List<TransactionModel>> syncBatchTransactions(
    List<Map<String, dynamic>> transactions,
  ) async {
    final list = <TransactionModel>[];
    for (final tx in transactions) {
      final res = await createTransaction(
        amount: (tx['amount'] as num).toDouble(),
        type: tx['type'] as String,
        accountId: tx['accountId'] as String,
        category: tx['category'] as String,
        date: tx['date'] is DateTime
            ? tx['date'] as DateTime
            : DateTime.parse(tx['date'].toString()),
        note: tx['note'] as String?,
      );
      list.add(res);
    }
    return list;
  }

  @override
  Future<List<TransactionModel>> getRecentTransactions({int limit = 5}) async => [];

  @override
  Future<TransactionModel?> getTransactionById(String transactionId) async => null;

  @override
  Future<List<TransactionModel>> getTransactions({
    String? accountId,
    String? type,
    String? category,
    String? startDate,
    String? endDate,
    int limit = 50,
  }) async => [];

  @override
  Future<TransactionModel> updateTransaction({
    required String transactionId,
    required double amount,
    required String type,
    required String accountId,
    required String category,
    required DateTime date,
    String? note,
  }) async {
    throw UnimplementedError();
  }
}

void main() {
  late FakeTransactionRepository fakeTxRepo;
  late BankSmsSyncRepository repository;

  setUp(() {
    fakeTxRepo = FakeTransactionRepository();
    repository = BankSmsSyncRepository(transactionRepository: fakeTxRepo);
  });

  group('BankSmsSyncRepository', () {
    test('parses authentic CBE SMS and identifies duplicate candidate on repeat', () {
      const msg =
          'Dear Customer, your Account 1000*******123 has been Credited with ETB 2,500.00 on 14/05/2024 10:15:30 by John Doe. Ref: FT24135XYZ. Current Balance is ETB 15,200.50.';

      final first = repository.parseRawSms(senderId: 'CBE', message: msg);
      expect(first.parsingStatus, ParsingStatus.parsed);
      expect(first.isDuplicateCandidate, isFalse);

      // Register transaction in duplicate detector
      repository.duplicateDetector.registerRecordedTransaction(
        bankCode: first.bankCode,
        accountSuffix: first.accountSuffix,
        reference: first.transactionReference,
      );

      final second = repository.parseRawSms(senderId: 'CBE', message: msg);
      expect(second.isDuplicateCandidate, isTrue);
      expect(second.duplicateMatchId, 'FT24135XYZ');
    });

    test('confirms valid detected transaction into transaction repository', () async {
      const msg =
          'Dear customer, you have received ETB 500.00 from 251911234567 (JOHN DOE). Your transaction number is CI41XYZ789 on 12/04/2024 14:32. Your current balance is ETB 1,250.00.';

      final parsed = repository.parseRawSms(senderId: '127', message: msg);

      final saved = await repository.confirmTransaction(
        detectedTx: parsed,
        targetAccountId: 'acc_telebirr_1',
        category: 'Income',
      );

      expect(saved.amount, 500.00);
      expect(saved.accountId, 'acc_telebirr_1');
      expect(saved.type, TransactionType.income);
      expect(fakeTxRepo.recorded.length, 1);
    });

    test('prevents confirmation of duplicate transaction', () async {
      const msg =
          'Dear customer, you have received ETB 500.00 from 251911234567. Your transaction number is CI41XYZ789 on 12/04/2024 14:32.';

      final parsed = repository.parseRawSms(senderId: '127', message: msg);

      await repository.confirmTransaction(
        detectedTx: parsed,
        targetAccountId: 'acc_telebirr_1',
        category: 'Income',
      );

      // Attempting to confirm the same transaction again throws StateError
      expect(
        () => repository.confirmTransaction(
          detectedTx: parsed,
          targetAccountId: 'acc_telebirr_1',
          category: 'Income',
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('successfully registers multiple accounts and toggles monitoring for 2nd account', () async {
      final acc1 = RegisteredBankAccount.create(
        id: 'acc_1',
        bankCode: 'CBE',
        bankName: 'Commercial Bank of Ethiopia',
        accountDisplayName: 'CBE Salary',
        rawAccountInput: '100012345678',
        hisabeAccountId: 'hisabe_1',
        hisabeAccountName: 'Salary',
      );

      final acc2 = RegisteredBankAccount.create(
        id: 'acc_2',
        bankCode: 'DASHEN',
        bankName: 'Dashen Bank',
        accountDisplayName: 'Dashen Personal',
        rawAccountInput: '2908123456812',
        hisabeAccountId: 'hisabe_2',
        hisabeAccountName: 'Personal',
      );

      // Save 1st account
      await repository.saveRegisteredAccount(acc1);
      var accounts = await repository.getRegisteredAccounts();
      expect(accounts.length, 1);
      expect(accounts.first.accountSuffix, '5678');

      // Save 2nd account
      await repository.saveRegisteredAccount(acc2);
      accounts = await repository.getRegisteredAccounts();
      expect(accounts.length, 2);
      expect(accounts.any((a) => a.id == 'acc_2' && a.bankCode == 'DASHEN'), isTrue);

      // Toggle monitoring for 2nd account to disabled
      await repository.toggleAccountMonitoring('acc_2', false);
      accounts = await repository.getRegisteredAccounts();
      final dashenAcc = accounts.firstWhere((a) => a.id == 'acc_2');
      expect(dashenAcc.isMonitoringEnabled, isFalse);

      // Re-enable monitoring for 2nd account
      await repository.toggleAccountMonitoring('acc_2', true);
      accounts = await repository.getRegisteredAccounts();
      final dashenAccActive = accounts.firstWhere((a) => a.id == 'acc_2');
      expect(dashenAccActive.isMonitoringEnabled, isTrue);
    });
  });
}
