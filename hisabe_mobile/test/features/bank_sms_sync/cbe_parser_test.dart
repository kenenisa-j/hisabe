import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/parser/parsers/cbe_parser.dart';

void main() {
  late CbeParser parser;

  setUp(() {
    parser = CbeParser();
  });

  group('CbeParser - Sender Identification', () {
    test('identifies verified CBE sender IDs', () {
      expect(parser.canParse('CBE', ''), isTrue);
      expect(parser.canParse('CBETXN', ''), isTrue);
      expect(parser.canParse('Commercial Bank of Ethiopia', ''), isTrue);
      expect(parser.canParse('889', ''), isTrue);
      expect(parser.canParse('cbe', ''), isTrue);
      expect(parser.canParse('8r8', ''), isTrue);
      expect(parser.canParse('8R8', ''), isTrue);
    });

    test('rejects unrelated sender IDs', () {
      expect(parser.canParse('UNKNOWN_BANK', ''), isFalse);
      expect(parser.canParse('TELEBIRR', ''), isFalse);
    });
  });

  group('CbeParser - Real Verified Transaction Formats', () {
    test('parses authentic credit / incoming transfer', () {
      const msg =
          'Dear Customer, your Account 1000*******123 has been Credited with ETB 2,500.00 on 14/05/2024 10:15:30 by John Doe. Ref: FT24135XYZ. Current Balance is ETB 15,200.50. Thank you for banking with CBE!';

      final result = parser.parse(senderId: 'CBE', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.bankCode, 'CBE');
      expect(result.amount, 2500.00);
      expect(result.currency, 'ETB');
      expect(result.direction, BankTransactionDirection.income);
      expect(result.transactionType, BankTransactionType.transferIn);
      expect(result.accountSuffix, '123');
      expect(result.transactionReference, 'FT24135XYZ');
      expect(result.senderOrCounterparty, 'John Doe');
      expect(result.availableBalance, 15200.50);
      expect(result.transactionDate, DateTime(2024, 5, 14, 10, 15, 30));
      expect(result.confidenceScore, greaterThan(0.9));
    });

    test('parses authentic debit / outgoing transfer with service charge', () {
      const msg =
          'Dear Customer, your Account 1000*******123 has been Debited with ETB 1,000.00 on 14/05/2024 11:30:00 for Mobile Transfer to Abebe Kebede. Ref: FT24135ABC. Current Balance is ETB 14,200.50. Service Charge: ETB 5.00.';

      final result = parser.parse(senderId: 'CBE', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.bankCode, 'CBE');
      expect(result.amount, 1000.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.transactionType, BankTransactionType.transferOut);
      expect(result.senderOrCounterparty, 'Abebe Kebede');
      expect(result.transactionReference, 'FT24135ABC');
      expect(result.availableBalance, 14200.50);
      expect(result.fee, 5.00);
    });

    test('parses authentic CBE 8r8 outgoing transfer with recipient in parentheses', () {
      const msg =
          'Dear Kenenisa Jelato Wate You have successfully transferred ETB 120.00 from account 1********6218 to account 1********0821 (Elias Assefa Feleke). Service charge of ETB 0.00 and VAT(15%) of ETB 0.00 and Disaster Recovery(5%) of 0.00 with total of ETB 120.00. Your current balance is ETB 4,354.74. Thanks for Banking with CBE. https://mreciept.cbe.com.et/v2-hfHCxO9bE11Eth2vdRGh for feedback: https://forms.gle/kGNGQpG3mQCCk3iD6';

      final result = parser.parse(senderId: '8r8', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.bankCode, 'CBE');
      expect(result.amount, 120.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.accountSuffix, '6218');
      expect(result.receiverName, 'Elias Assefa Feleke');
      expect(result.senderOrCounterparty, 'Elias Assefa Feleke');
      expect(result.receiverAccountMasked, '1********0821');
      expect(result.availableBalance, 4354.74);
    });

    test('parses authentic CBE 8r8 second outgoing transfer', () {
      const msg =
          'Dear Kenenisa Jelato Wate You have successfully transferred ETB 120.00 from account 1********6218 to account 1********0152 (Dursetu Areb Abdela). Service charge of ETB 0.00 and VAT(15%) of ETB 0.00 and Disaster Recovery(5%) of 0.00 with total of ETB 120.00. Your current balance is ETB 4,234.74. Thanks for Banking with CBE.';

      final result = parser.parse(senderId: '8r8', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 120.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.accountSuffix, '6218');
      expect(result.receiverName, 'Dursetu Areb Abdela');
      expect(result.senderOrCounterparty, 'Dursetu Areb Abdela');
      expect(result.receiverAccountMasked, '1********0152');
      expect(result.availableBalance, 4234.74);
    });

    test('parses authentic CBE 8r8 incoming transfer with sender in parentheses and destination account', () {
      const msg =
          'Dear Kenenisa Jelato Wate You have received ETB 375.00 from account 1********2782 (Murtessa Shoga Hussein) to your account 1********6218. Your current balance is ETB 4,609.74. Thanks for Banking with CBE. https://mreciept.cbe.com.et/v2-hfHCxO9tnW4PM3eM6hOo for feedback: https://forms.gle/kGNGQpG3mQCCk3iD6';

      final result = parser.parse(senderId: '8r8', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.bankCode, 'CBE');
      expect(result.amount, 375.00);
      expect(result.direction, BankTransactionDirection.income);
      expect(result.accountSuffix, '6218'); // MUST match user's account 6218, NOT sender's 2782!
      expect(result.senderName, 'Murtessa Shoga Hussein');
      expect(result.senderOrCounterparty, 'Murtessa Shoga Hussein');
      expect(result.senderAccountMasked, '1********2782');
      expect(result.availableBalance, 4609.74);
    });

    test('parses authentic ATM cash withdrawal', () {
      const msg =
          'Dear Customer, your Account 1000*******123 has been Debited with ETB 500.00 on 12/05/2024 at ATM. Ref: ATM987654. Balance: ETB 13,700.50.';

      final result = parser.parse(senderId: 'CBETXN', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 500.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.transactionType, BankTransactionType.withdrawal);
      expect(result.transactionReference, 'ATM987654');
      expect(result.availableBalance, 13700.50);
    });
  });

  group('CbeParser - Security and Non-Transaction Messages', () {
    test('strictly ignores and rejects OTP verification codes', () {
      const otpMsg =
          'Your CBE Birr verification code is 456789. Never share this code with anyone.';

      final result = parser.parse(senderId: 'CBE', message: otpMsg);

      expect(result.parsingStatus, ParsingStatus.ignoredOtp);
      expect(result.amount, 0.0);
      expect(result.rawMessage, isNull); // Ensures OTP is not retained
    });

    test('ignores promotional and marketing campaigns', () {
      const promoMsg =
          'Enjoy special discount with CBE Birr when you pay at selected merchants! Promo code: CBE2024';

      final result = parser.parse(senderId: 'CBE', message: promoMsg);

      expect(result.parsingStatus, ParsingStatus.ignoredSpam);
      expect(result.amount, 0.0);
    });

    test('returns unsupported for ambiguous non-financial messages', () {
      const invalidMsg = 'Thank you for contacting Commercial Bank of Ethiopia customer care.';

      final result = parser.parse(senderId: 'CBE', message: invalidMsg);

      expect(result.parsingStatus, ParsingStatus.unsupported);
      expect(result.failureReason, isNotNull);
    });
  });
}
