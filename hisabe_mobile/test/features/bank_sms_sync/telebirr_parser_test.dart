import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/parser/parsers/telebirr_parser.dart';

void main() {
  late TelebirrParser parser;

  setUp(() {
    parser = TelebirrParser();
  });

  group('TelebirrParser - Sender Identification', () {
    test('identifies verified Telebirr sender IDs (127, telebirr)', () {
      expect(parser.canParse('127', ''), isTrue);
      expect(parser.canParse('telebirr', ''), isTrue);
      expect(parser.canParse('Telebirr', ''), isTrue);
    });

    test('rejects unrelated sender IDs', () {
      expect(parser.canParse('889', ''), isFalse);
    });
  });

  group('TelebirrParser - Verified Real SMS Formats', () {
    test('parses incoming money transfer received', () {
      const msg =
          'Dear customer, you have received ETB 500.00 from 251911234567 (JOHN DOE). Your transaction number is CI41XYZ789 on 12/04/2024 14:32. Your current balance is ETB 1,250.00.';

      final result = parser.parse(senderId: '127', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.bankCode, 'TELEBIRR');
      expect(result.amount, 500.00);
      expect(result.direction, BankTransactionDirection.income);
      expect(result.transactionType, BankTransactionType.transferIn);
      expect(result.senderOrCounterparty, '251911234567 (JOHN DOE)');
      expect(result.transactionReference, 'CI41XYZ789');
      expect(result.availableBalance, 1250.00);
      expect(result.transactionDate, DateTime(2024, 4, 12, 14, 32));
    });

    test('parses outgoing money transfer with fee', () {
      const msg =
          'Dear customer, you have transferred ETB 200.00 to 251922334455 (JANE DOE). Trans. ID: CO82ABC123 on 15/04/2024 09:15. Your current balance is ETB 1,050.00. Transaction fee is ETB 0.00.';

      final result = parser.parse(senderId: 'telebirr', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 200.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.transactionType, BankTransactionType.transferOut);
      expect(result.senderOrCounterparty, '251922334455 (JANE DOE)');
      expect(result.transactionReference, 'CO82ABC123');
      expect(result.availableBalance, 1050.00);
      expect(result.fee, 0.00);
    });

    test('parses merchant payment with service fee', () {
      const msg =
          'Dear customer, you have paid ETB 350.00 to Supermarket XYZ. Transaction ID: CP93DEF456 on 16/04/2024 18:20. Current balance is ETB 700.00. Fee: ETB 1.00.';

      final result = parser.parse(senderId: '127', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 350.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.transactionType, BankTransactionType.payment);
      expect(result.senderOrCounterparty, 'Supermarket XYZ');
      expect(result.transactionReference, 'CP93DEF456');
      expect(result.availableBalance, 700.00);
      expect(result.fee, 1.00);
    });

    test('parses transfer using "sent" action', () {
      const msg =
          'Dear customer, you have sent ETB 300.00 to 251933445566 (Kebede). Transaction number is CI998877 on 11/05/2026 10:00. Your balance is ETB 1,200.00.';

      final result = parser.parse(senderId: '127', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 300.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.transactionType, BankTransactionType.transferOut);
      expect(result.receiverName, contains('Kebede'));
      expect(result.transactionReference, 'CI998877');
      expect(result.availableBalance, 1200.00);
    });

    test('parses Telebirr to Bank transfer with destination bank detection', () {
      const msg =
          'Dear customer, you have transferred ETB 1,000.00 to CBE account 100012345678 (Abebe Kebede). Transaction number is CI41XYZ789 on 12/04/2024 14:32. Your current balance is ETB 1,250.00.';

      final result = parser.parse(senderId: '127', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 1000.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.destinationBank, 'Commercial Bank of Ethiopia');
      expect(result.receiverAccountMasked, '****5678');
      expect(result.transactionReference, 'CI41XYZ789');
    });

    test('parses Telebirr to Commercial Bank of Ethiopia with full multi-word bank name', () {
      const msg =
          'Dear customer, you have transferred ETB 60.00 from your telebirr account 251962629009 to Commercial Bank of Ethiopia account number 1000466550152 on 20/11/2026 08:31:17. Transaction number DKK0EZ415Q. Your current balance is ETB 79.00. Fee is ETB 0.87.';

      final result = parser.parse(senderId: '127', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 60.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.destinationBank, 'Commercial Bank of Ethiopia');
      expect(result.receiverAccountMasked, '****0152');
      expect(result.accountSuffix, '9009');
      expect(result.receiverName, 'Account ****0152');
      expect(result.transactionReference, 'DKK0EZ415Q');
      expect(result.fee, 0.87);
      expect(result.availableBalance, 79.00);
    });

    test('parses Telebirr transfer to mobile phone without contact name', () {
      const msg =
          'Dear customer, you have transferred ETB 1.00 to 251912345678 on 20/11/2026 08:39. Transaction number DKK5EZHWKR. Your current balance is ETB 78.00.';

      final result = parser.parse(senderId: '127', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 1.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.receiverName, contains('251912345678'));
      expect(result.availableBalance, 78.00);
      expect(result.transactionReference, 'DKK5EZHWKR');
    });

    test('parses airtime and package purchase as expense', () {
      const msg =
          'Dear customer, you have successfully bought 50.00 ETB airtime on 10/05/2026 12:00. Your current balance is ETB 500.00.';

      final result = parser.parse(senderId: '127', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 50.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.availableBalance, 500.00);
    });
  });

  group('TelebirrParser - Security & Spam', () {
    test('strictly ignores one-time verification codes', () {
      const otpMsg =
          'Your telebirr one-time verification code is 123456. Do not share this code with anyone.';

      final result = parser.parse(senderId: '127', message: otpMsg);

      expect(result.parsingStatus, ParsingStatus.ignoredOtp);
      expect(result.amount, 0.0);
    });
  });
}
