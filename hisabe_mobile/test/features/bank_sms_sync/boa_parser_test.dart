import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/parser/parsers/boa_parser.dart';

void main() {
  late BoaParser parser;

  setUp(() {
    parser = BoaParser();
  });

  group('BoaParser - Sender Identification', () {
    test('identifies verified Bank of Abyssinia sender IDs', () {
      expect(parser.canParse('BOA', ''), isTrue);
      expect(parser.canParse('Abyssinia', ''), isTrue);
      expect(parser.canParse('BankOfAbyssinia', ''), isTrue);
    });

    test('rejects unrelated sender IDs', () {
      expect(parser.canParse('AWASH', ''), isFalse);
    });
  });

  group('BoaParser - Verified Real SMS Formats', () {
    test('parses credit transaction with counterparty and ref number', () {
      const msg =
          'Dear Customer, Your account 100****456 has been credited with ETB 3,000.00 on 2024-04-10 16:20:10. Reason: Transfer from ABEBE TESFAYE. Ref No: BOA987654321. Current balance is ETB 8,500.00.';

      final result = parser.parse(senderId: 'BOA', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.bankCode, 'BOA');
      expect(result.amount, 3000.00);
      expect(result.direction, BankTransactionDirection.income);
      expect(result.transactionType, BankTransactionType.transferIn);
      expect(result.accountSuffix, '456');
      expect(result.transactionReference, 'BOA987654321');
      expect(result.availableBalance, 8500.00);
      expect(result.transactionDate, DateTime(2024, 4, 10, 16, 20, 10));
    });

    test('parses debit transaction transfer', () {
      const msg =
          'Dear Customer, Your account 100****456 has been debited with ETB 1,200.00 on 2024-04-11 11:05:00. Transfer to KEBEDE ALEMU. Ref No: BOA123456789. Current balance is ETB 7,300.00.';

      final result = parser.parse(senderId: 'Abyssinia', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 1200.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.transactionType, BankTransactionType.transferOut);
      expect(result.transactionReference, 'BOA123456789');
      expect(result.availableBalance, 7300.00);
    });

    test('parses reversal / refund transaction', () {
      const msg =
          'Dear Customer, Your account 100****456 has been credited with ETB 500.00 on 2024-04-12 10:00:00. Reason: Reversal of transaction. Ref No: BOA333444. Current balance is ETB 7,800.00.';

      final result = parser.parse(senderId: 'BOA', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 500.00);
      expect(result.direction, BankTransactionDirection.reversal);
      expect(result.transactionType, BankTransactionType.reversal);
      expect(result.transactionReference, 'BOA333444');
    });
  });

  group('BoaParser - Security', () {
    test('strictly ignores OTP messages', () {
      const otpMsg = 'Your Bank of Abyssinia OTP is 789123. It is valid for 3 minutes.';

      final result = parser.parse(senderId: 'BOA', message: otpMsg);

      expect(result.parsingStatus, ParsingStatus.ignoredOtp);
      expect(result.amount, 0.0);
    });
  });
}
