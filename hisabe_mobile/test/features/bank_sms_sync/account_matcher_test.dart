import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/matching/account_matcher.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/registered_bank_account.dart';

void main() {
  group('AccountMatcher - Strict Registered Account Matching (Requirement B)', () {
    final cbeAccount = RegisteredBankAccount(
      id: 'acc_cbe_1',
      bankCode: 'CBE',
      bankName: 'Commercial Bank of Ethiopia',
      accountDisplayName: 'My CBE Salary',
      accountSuffix: '4821',
      maskedAccountNumber: '****4821',
      hisabeAccountId: 'hisabe_123',
      hisabeAccountName: 'CBE Checking',
      isMonitoringEnabled: true,
      createdAt: DateTime(2026, 1, 1),
    );

    final telebirrAccount = RegisteredBankAccount(
      id: 'acc_tele_1',
      bankCode: 'TELEBIRR',
      bankName: 'Telebirr Mobile Money',
      accountDisplayName: 'My Telebirr Wallet',
      accountSuffix: '3456',
      maskedAccountNumber: '****3456',
      hisabeAccountId: 'hisabe_456',
      hisabeAccountName: 'Telebirr Wallet',
      isMonitoringEnabled: true,
      createdAt: DateTime(2026, 1, 1),
    );

    final disabledAccount = RegisteredBankAccount(
      id: 'acc_boa_1',
      bankCode: 'BOA',
      bankName: 'Bank of Abyssinia',
      accountDisplayName: 'BOA Savings',
      accountSuffix: '9988',
      maskedAccountNumber: '****9988',
      hisabeAccountId: 'hisabe_789',
      hisabeAccountName: 'BOA Savings',
      isMonitoringEnabled: false, // Disabled
      createdAt: DateTime(2026, 1, 1),
    );

    final registeredAccounts = [cbeAccount, telebirrAccount, disabledAccount];

    test('successfully matches SMS with identical bank code and account suffix', () {
      final tx = ParsedBankTransaction(
        bankCode: 'CBE',
        bankName: 'Commercial Bank of Ethiopia',
        accountSuffix: '4821',
        amount: 1500.00,
        direction: BankTransactionDirection.expense,
        transactionType: BankTransactionType.transferOut,
        transactionDate: DateTime(2026, 5, 1),
        confidenceScore: 0.95,
        parsingStatus: ParsingStatus.parsed,
        fingerprint: 'fp_1',
      );

      final result = AccountMatcher.match(
        transaction: tx,
        registeredAccounts: registeredAccounts,
      );

      expect(result.isMatched, isTrue);
      expect(result.matchedAccount?.id, 'acc_cbe_1');
      expect(result.matchedAccount?.accountDisplayName, 'My CBE Salary');
    });

    test('rejects SMS when account suffix does not match registered account', () {
      final tx = ParsedBankTransaction(
        bankCode: 'CBE',
        bankName: 'Commercial Bank of Ethiopia',
        accountSuffix: '0000', // Unregistered suffix
        amount: 500.00,
        direction: BankTransactionDirection.income,
        transactionType: BankTransactionType.transferIn,
        transactionDate: DateTime(2026, 5, 1),
        confidenceScore: 0.95,
        parsingStatus: ParsingStatus.parsed,
        fingerprint: 'fp_2',
      );

      final result = AccountMatcher.match(
        transaction: tx,
        registeredAccounts: registeredAccounts,
      );

      expect(result.isMatched, isFalse);
      expect(result.failureReason, contains('does not match any of your registered'));
    });

    test('rejects SMS when monitoring is disabled for that account', () {
      final tx = ParsedBankTransaction(
        bankCode: 'BOA',
        bankName: 'Bank of Abyssinia',
        accountSuffix: '9988',
        amount: 200.00,
        direction: BankTransactionDirection.expense,
        transactionType: BankTransactionType.payment,
        transactionDate: DateTime(2026, 5, 1),
        confidenceScore: 0.95,
        parsingStatus: ParsingStatus.parsed,
        fingerprint: 'fp_3',
      );

      final result = AccountMatcher.match(
        transaction: tx,
        registeredAccounts: registeredAccounts,
      );

      expect(result.isMatched, isFalse);
      expect(result.failureReason, contains('No active registered account found'));
    });

    test('rejects SMS when SMS has no account suffix or identifier', () {
      final tx = ParsedBankTransaction(
        bankCode: 'CBE',
        bankName: 'Commercial Bank of Ethiopia',
        accountSuffix: null, // No suffix found in message
        amount: 1000.00,
        direction: BankTransactionDirection.income,
        transactionType: BankTransactionType.deposit,
        transactionDate: DateTime(2026, 5, 1),
        confidenceScore: 0.85,
        parsingStatus: ParsingStatus.parsed,
        fingerprint: 'fp_4',
      );

      final result = AccountMatcher.match(
        transaction: tx,
        registeredAccounts: registeredAccounts,
      );

      expect(result.isMatched, isFalse);
      expect(result.failureReason, contains('does not contain an account number or suffix'));
    });

    test('multi-currency isolation: disambiguates between Dashen ETB and USD accounts', () {
      final dashenEtbAccount = RegisteredBankAccount(
        id: 'acc_dashen_etb',
        bankCode: 'DASHEN',
        bankName: 'Dashen Bank',
        accountDisplayName: 'Dashen ETB Account',
        accountSuffix: '0812',
        maskedAccountNumber: '****0812',
        currency: 'ETB',
        hisabeAccountId: 'hisabe_etb',
        hisabeAccountName: 'ETB Checking',
        isMonitoringEnabled: true,
        createdAt: DateTime(2026, 1, 1),
      );

      final dashenUsdAccount = RegisteredBankAccount(
        id: 'acc_dashen_usd',
        bankCode: 'DASHEN',
        bankName: 'Dashen Bank',
        accountDisplayName: 'Dashen USD Account',
        accountSuffix: '0812', // Shares same account suffix root
        maskedAccountNumber: '****0812',
        currency: 'USD',
        hisabeAccountId: 'hisabe_usd',
        hisabeAccountName: 'USD Savings',
        isMonitoringEnabled: true,
        createdAt: DateTime(2026, 1, 1),
      );

      final accounts = [dashenEtbAccount, dashenUsdAccount];

      // 1. Incoming USD transaction from Dashen
      final usdTx = ParsedBankTransaction(
        bankCode: 'DASHEN',
        bankName: 'Dashen Bank',
        accountSuffix: '0812',
        amount: 100.00,
        currency: 'USD',
        direction: BankTransactionDirection.expense,
        transactionType: BankTransactionType.withdrawal,
        transactionDate: DateTime(2026, 5, 1),
        confidenceScore: 0.95,
        parsingStatus: ParsingStatus.parsed,
        fingerprint: 'fp_usd',
      );

      // Scanning with only ETB account rejects USD transaction
      final etbOnlyResult = AccountMatcher.match(
        transaction: usdTx,
        registeredAccounts: [dashenEtbAccount],
      );
      expect(etbOnlyResult.isMatched, isFalse);
      expect(etbOnlyResult.failureReason, contains('Account currency mismatch'));

      // Scanning with USD account matches
      final usdOnlyResult = AccountMatcher.match(
        transaction: usdTx,
        registeredAccounts: [dashenUsdAccount],
      );
      expect(usdOnlyResult.isMatched, isTrue);
      expect(usdOnlyResult.matchedAccount?.id, 'acc_dashen_usd');

      // Scanning with both accounts routes to the USD account
      final multiResult = AccountMatcher.match(
        transaction: usdTx,
        registeredAccounts: accounts,
      );
      expect(multiResult.isMatched, isTrue);
      expect(multiResult.matchedAccount?.id, 'acc_dashen_usd');
    });

    test('cross-bank isolation: rejects transaction from another bank with identical suffix', () {
      final cbeAcc = RegisteredBankAccount(
        id: 'acc_cbe',
        bankCode: 'CBE',
        bankName: 'Commercial Bank of Ethiopia',
        accountDisplayName: 'CBE Account',
        accountSuffix: '1234',
        maskedAccountNumber: '****1234',
        hisabeAccountId: 'hisabe_1',
        hisabeAccountName: 'CBE',
        isMonitoringEnabled: true,
        createdAt: DateTime(2026, 1, 1),
      );

      // Dashen transaction with suffix 1234
      final dashenTx = ParsedBankTransaction(
        bankCode: 'DASHEN',
        bankName: 'Dashen Bank',
        accountSuffix: '1234',
        amount: 500.00,
        direction: BankTransactionDirection.expense,
        transactionType: BankTransactionType.transferOut,
        transactionDate: DateTime(2026, 5, 1),
        confidenceScore: 0.95,
        parsingStatus: ParsingStatus.parsed,
        fingerprint: 'fp_dashen',
      );

      final result = AccountMatcher.match(
        transaction: dashenTx,
        registeredAccounts: [cbeAcc],
      );
      expect(result.isMatched, isFalse);
      expect(result.failureReason, contains('No active registered account found for provider Dashen Bank'));
    });

    test('suffix matching: matches registered 4811 to Dashen 3-digit SMS suffix 811', () {
      // Dashen Bank SMS masks accounts as '2908*******811', giving a 3-digit suffix '811'.
      // If the user registered their 4-digit suffix '4811' (or full number), it must match!
      final dashenAccount = RegisteredBankAccount(
        id: 'acc_dashen_4811',
        bankCode: 'DASHEN',
        bankName: 'Dashen Bank',
        accountDisplayName: 'Dashen ETB 4811',
        accountSuffix: '4811',
        maskedAccountNumber: '****4811',
        hisabeAccountId: 'hisabe_4811',
        hisabeAccountName: 'Dashen ETB',
        isMonitoringEnabled: true,
        createdAt: DateTime(2026, 1, 1),
      );

      // Transaction from Dashen SMS with 3-digit masked suffix '811'
      final tx811 = ParsedBankTransaction(
        bankCode: 'DASHEN',
        bankName: 'Dashen Bank',
        accountSuffix: '811',
        amount: 8219.56,
        direction: BankTransactionDirection.income,
        transactionType: BankTransactionType.transferIn,
        transactionDate: DateTime(2026, 11, 16),
        confidenceScore: 0.95,
        parsingStatus: ParsingStatus.parsed,
        fingerprint: 'fp_811',
      );

      final result = AccountMatcher.match(
        transaction: tx811,
        registeredAccounts: [dashenAccount],
      );

      expect(result.isMatched, isTrue);
      expect(result.matchedAccount?.id, 'acc_dashen_4811');
    });

    test('strict suffix matching: rejects transaction for different account suffix (812 vs 4811)', () {
      // User registered 4811 (ETB), transaction is for account suffix 812 (USD account)
      final dashenAccount = RegisteredBankAccount(
        id: 'acc_dashen_4811',
        bankCode: 'DASHEN',
        bankName: 'Dashen Bank',
        accountDisplayName: 'Dashen ETB 4811',
        accountSuffix: '4811',
        maskedAccountNumber: '****4811',
        hisabeAccountId: 'hisabe_4811',
        hisabeAccountName: 'Dashen ETB',
        isMonitoringEnabled: true,
        createdAt: DateTime(2026, 1, 1),
      );

      final tx812 = ParsedBankTransaction(
        bankCode: 'DASHEN',
        bankName: 'Dashen Bank',
        accountSuffix: '812',
        amount: 50.00,
        direction: BankTransactionDirection.expense,
        transactionType: BankTransactionType.withdrawal,
        transactionDate: DateTime(2026, 11, 16),
        confidenceScore: 0.95,
        parsingStatus: ParsingStatus.parsed,
        fingerprint: 'fp_812',
      );

      final result = AccountMatcher.match(
        transaction: tx812,
        registeredAccounts: [dashenAccount],
      );

      // 4811 does NOT end with 812!
      expect(result.isMatched, isFalse);
      expect(result.failureReason, contains('does not match'));
    });

    test('strict suffix matching: DOES match when SMS suffix ends with registered suffix', () {
      // User registered suffix '4811', SMS shows full account like '29084811'
      // txSuffix '29084811' endsWith '4811' → should match
      final dashenAccount = RegisteredBankAccount(
        id: 'acc_dashen_4811',
        bankCode: 'DASHEN',
        bankName: 'Dashen Bank',
        accountDisplayName: 'Dashen ETB 4811',
        accountSuffix: '4811',
        maskedAccountNumber: '****4811',
        hisabeAccountId: 'hisabe_4811',
        hisabeAccountName: 'Dashen ETB',
        isMonitoringEnabled: true,
        createdAt: DateTime(2026, 1, 1),
      );

      final txLongSuffix = ParsedBankTransaction(
        bankCode: 'DASHEN',
        bankName: 'Dashen Bank',
        accountSuffix: '29084811',
        amount: 500.00,
        direction: BankTransactionDirection.expense,
        transactionType: BankTransactionType.transferOut,
        transactionDate: DateTime(2026, 11, 16),
        confidenceScore: 0.95,
        parsingStatus: ParsingStatus.parsed,
        fingerprint: 'fp_long',
      );

      final result = AccountMatcher.match(
        transaction: txLongSuffix,
        registeredAccounts: [dashenAccount],
      );

      expect(result.isMatched, isTrue);
      expect(result.matchedAccount?.id, 'acc_dashen_4811');
    });
  });
}
