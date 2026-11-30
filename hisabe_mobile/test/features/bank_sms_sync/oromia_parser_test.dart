import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/parser/parsers/oromia_parser.dart';

void main() {
  late OromiaParser parser;

  setUp(() {
    parser = OromiaParser();
  });

  group('OromiaParser - Sender Identification', () {
    test('identifies verified Oromia Bank / Coopbank sender IDs', () {
      expect(parser.canParse('OromiaBank', ''), isTrue);
      expect(parser.canParse('COOP', ''), isTrue);
      expect(parser.canParse('CoopBank', ''), isTrue);
      expect(parser.canParse('Cooperative Bank of Oromia', ''), isTrue);
    });

    test('rejects unrelated sender IDs', () {
      expect(parser.canParse('DASHEN', ''), isFalse);
    });
  });

  group('OromiaParser - Verified Real SMS Formats', () {
    test('parses credit transaction', () {
      const msg =
          'Dear Customer, your account 101****321 has been credited with ETB 1,500.00 on 10/05/2024 14:00. Ref: CBO11223344. Available Balance: ETB 6,500.00.';

      final result = parser.parse(senderId: 'COOP', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.bankCode, 'OROMIA');
      expect(result.amount, 1500.00);
      expect(result.direction, BankTransactionDirection.income);
      expect(result.accountSuffix, '321');
      expect(result.transactionReference, 'CBO11223344');
      expect(result.availableBalance, 6500.00);
      expect(result.transactionDate, DateTime(2024, 5, 10, 14, 0));
    });

    test('parses debit transaction', () {
      const msg =
          'Dear Customer, your account 101****321 has been debited with ETB 500.00 on 10/05/2024 16:30. Ref: CBO44332211. Available Balance: ETB 6,000.00.';

      final result = parser.parse(senderId: 'OromiaBank', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 500.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.transactionReference, 'CBO44332211');
      expect(result.availableBalance, 6000.00);
    });
  });

  group('OromiaParser - Security', () {
    test('strictly ignores OTP verification codes', () {
      const otpMsg = 'Your verification code is 889900. Do not share with anyone.';

      final result = parser.parse(senderId: 'COOP', message: otpMsg);

      expect(result.parsingStatus, ParsingStatus.ignoredOtp);
      expect(result.amount, 0.0);
    });
  });
}
