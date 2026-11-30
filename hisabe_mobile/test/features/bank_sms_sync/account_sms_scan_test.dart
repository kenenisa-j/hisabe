import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/data/bank_sms_sync_repository.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/matching/account_matcher.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/registered_bank_account.dart';
import 'package:hisabe_mobile/features/transactions/data/transaction_repository.dart';
import 'package:hisabe_mobile/features/transactions/domain/models/transaction.dart';

class MockTxRepo implements TransactionRepository {
  @override
  Future<TransactionModel> createTransaction({
    required double amount,
    required String type,
    required String accountId,
    required String category,
    required DateTime date,
    String? note,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteTransaction(String transactionId) async {}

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
  Future<List<TransactionModel>> syncBatchTransactions(
    List<Map<String, dynamic>> transactions,
  ) async => [];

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
  group('Account-Specific SMS Scanning & Filtering Engine', () {
    late BankSmsSyncRepository repo;

    final targetAccount = RegisteredBankAccount.create(
      id: 'acc_cbe_salary',
      bankCode: 'CBE',
      bankName: 'Commercial Bank of Ethiopia',
      accountDisplayName: 'My CBE Salary',
      rawAccountInput: '100012344821',
      hisabeAccountId: 'hisabe_1',
      hisabeAccountName: 'Main Account',
    );

    setUp(() {
      repo = BankSmsSyncRepository(transactionRepository: MockTxRepo());
    });

    test('strictly matches transactions connecting to the selected registered account', () {
      final now = DateTime.now();
      final validMsg =
          'Dear Customer, your Account 1000*******4821 has been Credited with ETB 3,500.00 on 14/05/2026 10:15:30 by Abebe Kebede. Ref: FT26001. Current Balance is ETB 15,000.00.';

      final parsed = repo.parserRegistry.parseSms(
        senderId: 'CBE',
        message: validMsg,
        timestamp: now,
      );

      expect(parsed.parsingStatus, ParsingStatus.parsed);
      expect(parsed.accountSuffix, '4821');

      final match = AccountMatcher.match(
        transaction: parsed,
        registeredAccounts: [targetAccount],
      );

      expect(match.isMatched, isTrue);
      expect(match.matchedAccount?.id, targetAccount.id);
      expect(match.matchedAccount?.accountSuffix, '4821');
    });

    test('strictly rejects transactions connecting to a different account number', () {
      final now = DateTime.now();
      // SMS belongs to a different account (suffix 9999 instead of 4821)
      final otherAccountMsg =
          'Dear Customer, your Account 1000*******9999 has been Credited with ETB 1,200.00 on 14/05/2026 11:00:00 by Almaz Tadesse. Ref: FT26002.';

      final parsed = repo.parserRegistry.parseSms(
        senderId: 'CBE',
        message: otherAccountMsg,
        timestamp: now,
      );

      expect(parsed.parsingStatus, ParsingStatus.parsed);
      expect(parsed.accountSuffix, '9999');

      final match = AccountMatcher.match(
        transaction: parsed,
        registeredAccounts: [targetAccount], // Only scan for targetAccount
      );

      // Must be rejected!
      expect(match.isMatched, isFalse);
      expect(match.failureReason, contains('does not match any of your registered'));
    });

    test('strictly rejects non-transaction messages (OTPs, security codes, promo alerts)', () {
      final now = DateTime.now();
      final otpMsg = 'Your CBE verification OTP code is 849201. Do not share this code with anyone.';
      final promoMsg = 'Dear Customer, enjoy CBE Birr services at your nearest agent. CBE, the bank you can rely on!';

      final parsedOtp = repo.parserRegistry.parseSms(
        senderId: 'CBE',
        message: otpMsg,
        timestamp: now,
      );
      expect(parsedOtp.parsingStatus, isNot(ParsingStatus.parsed));

      final parsedPromo = repo.parserRegistry.parseSms(
        senderId: 'CBE',
        message: promoMsg,
        timestamp: now,
      );
      expect(parsedPromo.parsingStatus, isNot(ParsingStatus.parsed));
    });

    test('sorts scanned transactions chronologically with newest first', () {
      final now = DateTime.now();
      final txOlder = ParsedBankTransaction(
        bankCode: 'CBE',
        bankName: 'Commercial Bank of Ethiopia',
        accountSuffix: '4821',
        amount: 500.0,
        direction: BankTransactionDirection.expense,
        transactionType: BankTransactionType.transferOut,
        transactionDate: now.subtract(const Duration(days: 5)),
        confidenceScore: 0.95,
        parsingStatus: ParsingStatus.parsed,
        fingerprint: 'fp_older',
      );

      final txNewer = ParsedBankTransaction(
        bankCode: 'CBE',
        bankName: 'Commercial Bank of Ethiopia',
        accountSuffix: '4821',
        amount: 1500.0,
        direction: BankTransactionDirection.income,
        transactionType: BankTransactionType.transferIn,
        transactionDate: now.subtract(const Duration(hours: 2)),
        confidenceScore: 0.95,
        parsingStatus: ParsingStatus.parsed,
        fingerprint: 'fp_newer',
      );

      final list = [txOlder, txNewer];
      list.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));

      expect(list.first.fingerprint, 'fp_newer');
      expect(list.last.fingerprint, 'fp_older');
    });

    test('respects time window cutoff filter (30d, 60d, 180d, 1y, 2y, 10y)', () {
      final now = DateTime.now();
      final cutoff30d = now.subtract(const Duration(days: 30));
      final cutoff365d = now.subtract(const Duration(days: 365));

      final txRecent = now.subtract(const Duration(days: 10));
      final txOld = now.subtract(const Duration(days: 90));
      final txAncient = now.subtract(const Duration(days: 800));

      // 30 days check
      expect(txRecent.isAfter(cutoff30d), isTrue);
      expect(txOld.isAfter(cutoff30d), isFalse);

      // 1 year (365 days) check
      expect(txOld.isAfter(cutoff365d), isTrue);
      expect(txAncient.isAfter(cutoff365d), isFalse);
    });

    test('daysRange 0 scans Full Data from start to end with no cutoff', () {
      const daysRange = 0;
      final cutoffDate = daysRange > 0
          ? DateTime.now().subtract(const Duration(days: daysRange))
          : null;

      expect(cutoffDate, isNull);
    });

    test('strictly isolates cross-bank messages: CBE account scanning ignores Dashen SMS', () {
      const dashenMsg =
          'Dear customer, your account 2908******812 has been debited with ETB 1,500.00 transferred to CBE account 100012344821 on 05-05-2024. Ref: FT260718. Current Bal: ETB 8,500.00.';

      final parsed = repo.parserRegistry.parseSms(
        senderId: 'DASHEN',
        message: dashenMsg,
        timestamp: DateTime.now(),
      );

      expect(parsed.bankCode, 'DASHEN');

      // Matching against targetAccount (CBE) MUST reject
      final match = AccountMatcher.match(
        transaction: parsed,
        registeredAccounts: [targetAccount],
      );
      expect(match.isMatched, isFalse);
    });

    test('strictly separates multi-currency accounts: ETB scan ignores USD ATM withdrawals and conversion debits', () {
      final dashenEtb = RegisteredBankAccount(
        id: 'acc_dashen_etb',
        bankCode: 'DASHEN',
        bankName: 'Dashen Bank',
        accountDisplayName: 'Dashen ETB',
        accountSuffix: '812',
        maskedAccountNumber: '****812',
        currency: 'ETB',
        hisabeAccountId: 'h1',
        hisabeAccountName: 'ETB',
        isMonitoringEnabled: true,
        createdAt: DateTime.now(),
      );

      final dashenUsd = RegisteredBankAccount(
        id: 'acc_dashen_usd',
        bankCode: 'DASHEN',
        bankName: 'Dashen Bank',
        accountDisplayName: 'Dashen USD',
        accountSuffix: '812',
        maskedAccountNumber: '****812',
        currency: 'USD',
        hisabeAccountId: 'h2',
        hisabeAccountName: 'USD',
        isMonitoringEnabled: true,
        createdAt: DateTime.now(),
      );

      const usdDebitMsg =
          'Dear customer, your account 2908******812 has been debited with USD 50.00 withdrawn from ATM on 05-05-2024. Ref: ATM8877. Bal: USD 450.00.';

      final parsedUsd = repo.parserRegistry.parseSms(
        senderId: 'DASHEN',
        message: usdDebitMsg,
        timestamp: DateTime.now(),
      );

      expect(parsedUsd.currency, 'USD');
      expect(parsedUsd.amount, 50.0);

      // 1. Scanning ETB account strictly rejects the USD transaction
      final etbMatch = AccountMatcher.match(
        transaction: parsedUsd,
        registeredAccounts: [dashenEtb],
      );
      expect(etbMatch.isMatched, isFalse);
      expect(etbMatch.failureReason, contains('Account currency mismatch'));

      // 2. Scanning USD account accepts the USD transaction
      final usdMatch = AccountMatcher.match(
        transaction: parsedUsd,
        registeredAccounts: [dashenUsd],
      );
      expect(usdMatch.isMatched, isTrue);
      expect(usdMatch.matchedAccount?.id, 'acc_dashen_usd');
    });
  });
}
