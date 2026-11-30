import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/parser/parsers/awash_parser.dart';

void main() {
  late AwashParser parser;

  setUp(() {
    parser = AwashParser();
  });

  group('AwashParser - Sender Identification', () {
    test('identifies verified Awash Bank sender IDs', () {
      expect(parser.canParse('AwashBank', ''), isTrue);
      expect(parser.canParse('AWASH', ''), isTrue);
      expect(parser.canParse('awash', ''), isTrue);
    });

    test('rejects unrelated sender IDs', () {
      expect(parser.canParse('BOA', ''), isFalse);
    });
  });

  group('AwashParser - Verified Real SMS Formats', () {
    test('parses credit transaction with reference', () {
      const msg =
          'Dear Customer, your Awash Bank account 013****999 has been credited with ETB 5,000.00 on 2024/05/18 15:30. Reference: AWB55667788. Current Balance: ETB 25,000.00.';

      final result = parser.parse(senderId: 'AwashBank', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.bankCode, 'AWASH');
      expect(result.amount, 5000.00);
      expect(result.direction, BankTransactionDirection.income);
      expect(result.accountSuffix, '999');
      expect(result.transactionReference, 'AWB55667788');
      expect(result.availableBalance, 25000.00);
      expect(result.transactionDate, DateTime(2024, 5, 18, 15, 30));
    });

    test('parses debit transaction', () {
      const msg =
          'Dear Customer, your Awash Bank account 013****999 has been debited with ETB 800.00 on 2024/05/19 12:10. Reference: AWB99887766. Current Balance: ETB 24,200.00.';

      final result = parser.parse(senderId: 'AWASH', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 800.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.transactionReference, 'AWB99887766');
      expect(result.availableBalance, 24200.00);
    });
  });

  group('AwashParser - Security', () {
    test('strictly ignores OTP messages', () {
      const otpMsg = 'Awash Bank OTP: 321654. Do not disclose.';

      final result = parser.parse(senderId: 'AwashBank', message: otpMsg);

      expect(result.parsingStatus, ParsingStatus.ignoredOtp);
      expect(result.amount, 0.0);
    });
  });
}
