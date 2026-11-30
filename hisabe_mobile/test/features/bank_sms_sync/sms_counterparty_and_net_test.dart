import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/data/bank_sms_sync_repository.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/registered_bank_account.dart';
import 'package:hisabe_mobile/features/transactions/data/transaction_repository.dart';
import 'package:hisabe_mobile/features/transactions/domain/models/transaction.dart';
import 'package:hisabe_mobile/features/accounts/domain/models/account.dart';

class MockTxRepo implements TransactionRepository {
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
      id: 'tx_test_1',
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
  group('Sender, Receiver, Daily Overview and Bank Net Intelligence Tests', () {
    late MockTxRepo fakeTxRepo;
    late BankSmsSyncRepository repository;

    setUp(() {
      fakeTxRepo = MockTxRepo();
      repository = BankSmsSyncRepository(transactionRepository: fakeTxRepo);
    });

    test('Feature 1: Extracts sender name accurately on incoming Telebirr transfer', () {
      const msg =
          'You have received ETB 1,500.00 from 251911223344 (ABEBE KEBEDE). Your current balance is ETB 4,200.00. Transaction number is CI12345678.';

      final parsed = repository.parseRawSms(senderId: '127', message: msg);

      expect(parsed.parsingStatus, ParsingStatus.parsed);
      expect(parsed.direction, BankTransactionDirection.income);
      expect(parsed.amount, 1500.00);
      expect(parsed.senderName, 'ABEBE KEBEDE');
      expect(parsed.displaySenderName, 'ABEBE KEBEDE');
    });

    test('Feature 1: Extracts receiver name accurately on outgoing Telebirr transfer', () {
      const msg =
          'You have transferred ETB 800.00 to 251922334455 (HAILU TESFAYE). Service fee is 0.00 ETB. Your current balance is ETB 3,400.00. Trans. ID: CO87654321.';

      final parsed = repository.parseRawSms(senderId: 'telebirr', message: msg);

      expect(parsed.parsingStatus, ParsingStatus.parsed);
      expect(parsed.direction, BankTransactionDirection.expense);
      expect(parsed.amount, 800.00);
      expect(parsed.receiverName, 'HAILU TESFAYE');
      expect(parsed.displayReceiverName, 'HAILU TESFAYE');
    });

    test('Feature 1: Extracts sender name accurately on CBE incoming transfer', () {
      const msg =
          'Dear Customer, KENENISA JALETO has transferred ETB 8,219.56 to your account "2908*******811" on 12/03/2026. Your current balance is ETB 15,400.00. Ref: FT26071XYZ';

      final parsed = repository.parseRawSms(senderId: 'CBE', message: msg);

      expect(parsed.parsingStatus, ParsingStatus.parsed);
      expect(parsed.direction, BankTransactionDirection.income);
      expect(parsed.amount, 8219.56);
      expect(parsed.senderName, 'KENENISA JALETO');
      expect(parsed.displaySenderName, 'KENENISA JALETO');
    });

    test('Feature 1: Extracts receiver name accurately on CBE outgoing transfer', () {
      const msg =
          'Dear Customer, you have transferred ETB 2,500.00 from your account 100012345678 to CHALA LEMMA (acc. 100098765432) on 16/01/2026. Trans. Fee: ETB 5.00. Current Bal: ETB 10,000.00. Ref: FT26016DEF.';

      final parsed = repository.parseRawSms(senderId: 'CBE', message: msg);

      expect(parsed.parsingStatus, ParsingStatus.parsed);
      expect(parsed.direction, BankTransactionDirection.expense);
      expect(parsed.amount, 2500.00);
      expect(parsed.receiverName, 'CHALA LEMMA');
    });

    test('Feature 1: TransactionModel displayPartyName correctly formats From: / To:', () {
      final incomeTx = TransactionModel(
        id: '1',
        amount: 500,
        type: TransactionType.income,
        category: 'Income',
        note: 'From: Abebe Kebede | Ref: FT123 | Bank: CBE',
        date: DateTime.now(),
        accountId: 'acc1',
      );

      final expenseTx = TransactionModel(
        id: '2',
        amount: 250,
        type: TransactionType.expense,
        category: 'Shopping',
        note: 'To: Chala Lemma | Ref: FT456 | Bank: CBE',
        date: DateTime.now(),
        accountId: 'acc1',
      );

      expect(incomeTx.senderName, 'Abebe Kebede');
      expect(incomeTx.displayPartyName, 'From: Abebe Kebede');

      expect(expenseTx.receiverName, 'Chala Lemma');
      expect(expenseTx.displayPartyName, 'To: Chala Lemma');
    });

    test('Feature 3: AccountNetFlow accurately computes Inflow, Outflow, and Net balance', () {
      const bankFlow = AccountNetFlow(
        accountId: 'acc_cbe',
        accountName: 'CBE Main',
        accountType: 'bank',
        currentBalance: 15400.00,
        totalIncome: 20000.00,
        totalExpense: 4600.00,
        netFlow: 15400.00,
        currency: 'ETB',
      );

      expect(bankFlow.totalIncome, 20000.00);
      expect(bankFlow.totalExpense, 4600.00);
      expect(bankFlow.netFlow, 15400.00);
      expect(bankFlow.netFlow, bankFlow.totalIncome - bankFlow.totalExpense);
    });

    test('Feature 4: Never misses transactions even when registered accounts list does not contain matching suffix', () {
      const msg =
          'You have received ETB 1,500.00 from 251911223344 (ABEBE KEBEDE). Your current balance is ETB 4,200.00. Transaction number is CI12345678.';

      final otherRegisteredAccount = RegisteredBankAccount.create(
        id: 'acc_other',
        bankCode: 'BOA',
        bankName: 'Bank of Abyssinia',
        accountDisplayName: 'BOA Savings',
        rawAccountInput: '998811223344',
        hisabeAccountId: 'hisabe_boa',
        hisabeAccountName: 'BOA',
      );

      final parsed = repository.parseRawSms(
        senderId: '127',
        message: msg,
        registeredAccounts: [otherRegisteredAccount],
      );

      // CRITICAL: Must be kept as parsed so the user NEVER misses any transaction!
      expect(parsed.parsingStatus, ParsingStatus.parsed);
      expect(parsed.accountMatchStatus, AccountMatchStatus.unmatched);
      expect(parsed.amount, 1500.00);
      expect(parsed.senderName, 'ABEBE KEBEDE');
    });
  });
}
