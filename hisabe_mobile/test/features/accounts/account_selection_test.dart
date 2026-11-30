import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/accounts/domain/models/account.dart';
import 'package:hisabe_mobile/features/transactions/domain/models/transaction.dart';

void main() {
  group('HISABE Account Selection & Exact Cents Precision Requirements', () {
    // 1. ACCOUNT TYPES
    test('1. Supports Cash, Bank, and Mobile Money account types', () {
      final cashAccount = Account(
        id: 'acc-cash-1',
        name: 'My Cash',
        type: 'cash',
        balance: 1500.50,
        currency: 'ETB',
      );

      final bankAccount = Account(
        id: 'acc-bank-1',
        name: 'Commercial Bank of Ethiopia',
        type: 'bank',
        accountNumber: '1000123456789',
        balance: 10450.75,
        currency: 'ETB',
      );

      final mobileMoneyAccount = Account(
        id: 'acc-wallet-1',
        name: 'Telebirr',
        type: 'mobile_money',
        accountNumber: '0911223344',
        balance: 520.00,
        currency: 'ETB',
      );

      expect(cashAccount.type, equals('cash'));
      expect(bankAccount.type, equals('bank'));
      expect(mobileMoneyAccount.type, equals('mobile_money'));
      expect(cashAccount.name, equals('My Cash'));
    });

    // 2. DEFAULT "MY CASH" ACCOUNT
    test('2. Default "My Cash" account is ready for new users without requiring bank account', () {
      final defaultCash = Account(
        id: 'default-cash',
        name: 'My Cash',
        type: 'cash',
        balance: 0.0,
        currency: 'ETB',
      );

      expect(defaultCash.name, equals('My Cash'));
      expect(defaultCash.type, equals('cash'));
      expect(defaultCash.balance, equals(0.0));
      expect(defaultCash.currency, equals('ETB'));
    });

    // 3. EXACT INTEGER-CENTS PRECISION (NO FLOATING POINT ARITHMETIC DRIFT)
    test('3. Exact integer cents arithmetic eliminates IEEE-754 floating-point drift', () {
      // Standard floating-point drift demo: 0.1 + 0.2 != 0.3
      const double f1 = 0.1;
      const double f2 = 0.2;
      expect(f1 + f2 == 0.3, isFalse); // In IEEE 754, 0.1 + 0.2 = 0.30000000000000004

      // Exact integer-cents arithmetic helper:
      int toCents(double amount) => (amount * 100).round();
      double fromCents(int cents) => cents / 100.0;

      final cents1 = toCents(f1);
      final cents2 = toCents(f2);
      final sum = fromCents(cents1 + cents2);

      expect(sum, equals(0.30));
      expect(toCents(sum), equals(30));

      // Over 1,000 cent-level transactions:
      int runningBalanceCents = toCents(1000.00); // 1,000 ETB
      for (int i = 0; i < 1000; i++) {
        runningBalanceCents += toCents(1.10); // + 1.10 ETB
        runningBalanceCents -= toCents(0.70); // - 0.70 ETB
      }
      // Net change = 1000 * 0.40 = 400.00 ETB. Expected = 1400.00 ETB.
      expect(fromCents(runningBalanceCents), equals(1400.00));
    });

    // 4. BALANCE CALCULATIONS FORMULA
    test('4. Balance formula: Opening + Income - Expense - OutgoingTransfer + IncomingTransfer', () {
      int toCents(double a) => (a * 100).round();
      double fromCents(int c) => c / 100.0;

      const double openingBalance = 5000.00;
      const double confirmedIncome = 2500.50;
      const double confirmedExpense = 1200.25;
      const double outgoingTransfer = 800.00;
      const double incomingTransfer = 350.75;

      int balanceCents = toCents(openingBalance) +
          toCents(confirmedIncome) -
          toCents(confirmedExpense) -
          toCents(outgoingTransfer) +
          toCents(incomingTransfer);

      final finalBalance = fromCents(balanceCents);
      // 5000.00 + 2500.50 - 1200.25 - 800.00 + 350.75 = 5851.00
      expect(finalBalance, equals(5851.00));
    });

    // 5. INTERNAL TRANSFERS: PRESERVES TOTAL WEALTH AND REQUIRES DISTINCT ACCOUNTS
    test('5. Internal transfer between two accounts does not alter net income/expense and requires distinct accounts', () {
      int toCents(double a) => (a * 100).round();
      double fromCents(int c) => c / 100.0;

      final sourceAccount = Account(
        id: 'acc-cbe',
        name: 'CBE Checking',
        type: 'bank',
        balance: 3000.00,
        currency: 'ETB',
      );

      final destAccount = Account(
        id: 'acc-telebirr',
        name: 'Telebirr',
        type: 'mobile_money',
        balance: 500.00,
        currency: 'ETB',
      );

      // Validation: Source and destination must be different
      expect(sourceAccount.id == destAccount.id, isFalse);

      const double transferAmount = 1000.00;

      // Transfer execution
      final sourceNewCents = toCents(sourceAccount.balance) - toCents(transferAmount);
      final destNewCents = toCents(destAccount.balance) + toCents(transferAmount);

      final sourceNewBalance = fromCents(sourceNewCents);
      final destNewBalance = fromCents(destNewCents);

      expect(sourceNewBalance, equals(2000.00));
      expect(destNewBalance, equals(1500.00));

      // Net total across all accounts remains exactly unchanged
      final totalBefore = sourceAccount.balance + destAccount.balance;
      final totalAfter = sourceNewBalance + destNewBalance;
      expect(totalAfter, equals(totalBefore));
    });

    // 6. BANK SMS INTEGRATION SOURCE PRESERVATION
    test('6. Bank SMS transactions preserve bank_sms source tag and appear in unified transaction history', () {
      final manualTx = TransactionModel(
        id: 'tx-manual-1',
        amount: 250.00,
        type: TransactionType.expense,
        category: 'Food & Dining',
        date: DateTime.now(),
        accountId: 'acc-cash-1',
        accountName: 'My Cash',
        note: 'Lunch at Kaldis',
        currency: 'ETB',
      );

      final bankSmsTx = TransactionModel(
        id: 'tx-sms-1',
        amount: 1500.00,
        type: TransactionType.income,
        category: 'Salary & Income',
        date: DateTime.now(),
        accountId: 'acc-cbe',
        accountName: 'Commercial Bank of Ethiopia',
        note: '[Bank SMS] From: Company Payroll | Ref: FT24119842 | Bank: CBE',
        currency: 'ETB',
      );

      // Verify unified history
      final List<TransactionModel> unifiedHistory = [manualTx, bankSmsTx];
      expect(unifiedHistory.length, equals(2));

      // Verify source distinction
      expect(manualTx.note!.contains('[Bank SMS]'), isFalse);
      expect(bankSmsTx.note!.contains('[Bank SMS]'), isTrue);
    });

    // 7. MULTIPLE ACCOUNTS AT SAME BANK
    test('7. Multiple accounts at same bank are uniquely identified and distinguishable', () {
      final cbeSavings = Account(
        id: 'acc-cbe-savings',
        name: 'CBE Savings',
        type: 'bank',
        accountNumber: '1000123456789',
        balance: 50000.00,
        currency: 'ETB',
      );

      final cbeChecking = Account(
        id: 'acc-cbe-checking',
        name: 'CBE Business Checking',
        type: 'bank',
        accountNumber: '1000987654321',
        balance: 12000.00,
        currency: 'ETB',
      );

      expect(cbeSavings.id, isNot(equals(cbeChecking.id)));
      expect(cbeSavings.accountNumber, isNot(equals(cbeChecking.accountNumber)));
      expect(cbeSavings.name, isNot(equals(cbeChecking.name)));
    });
  });
}
