import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/parser/parsers/dashen_parser.dart';

void main() {
  late DashenParser parser;

  setUp(() {
    parser = DashenParser();
  });

  group('DashenParser - Sender Identification', () {
    test('identifies verified Dashen Bank sender IDs', () {
      expect(parser.canParse('DashenBank', ''), isTrue);
      expect(parser.canParse('DASHEN', ''), isTrue);
      expect(parser.canParse('Dashn', ''), isTrue);
      expect(parser.canParse('DASHN', ''), isTrue);
      expect(parser.canParse('Amole', ''), isTrue);
    });

    test('rejects unrelated sender IDs', () {
      expect(parser.canParse('CBE', ''), isFalse);
    });
  });

  group('DashenParser - Verified Real SMS Formats', () {
    test('parses credit transaction', () {
      const msg =
          'Dear customer, your account 123****789 has been credited with ETB 4,000.00 on 05-05-2024 13:40:00. Ref: DSH87654321. Your current balance is ETB 12,000.00.';

      final result = parser.parse(senderId: 'DashenBank', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.bankCode, 'DASHEN');
      expect(result.amount, 4000.00);
      expect(result.direction, BankTransactionDirection.income);
      expect(result.accountSuffix, '789');
      expect(result.transactionReference, 'DSH87654321');
      expect(result.availableBalance, 12000.00);
      expect(result.transactionDate, DateTime(2024, 5, 5, 13, 40, 0));
    });

    test('parses payment debit transaction', () {
      const msg =
          'Dear customer, your account 123****789 has been debited with ETB 1,500.00 on 06-05-2024 09:20:00. Paid to Supermarket. Ref: DSH12345678. Your current balance is ETB 10,500.00.';

      final result = parser.parse(senderId: 'DASHEN', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 1500.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.transactionType, BankTransactionType.payment);
      expect(result.senderOrCounterparty, 'Supermarket');
      expect(result.transactionReference, 'DSH12345678');
      expect(result.availableBalance, 10500.00);
    });

    test('extracts destination bank and counterparty recipient in interbank transfer', () {
      const msg =
          'Dear customer, your account 2908******812 has been debited with ETB 1,500.00 transferred to Abebe Kebede at CBE on 05-05-2024 10:00:00. Ref: FT260718. Current Bal: ETB 8,500.00.';

      final result = parser.parse(senderId: 'DASHEN', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 1500.00);
      expect(result.currency, 'ETB');
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.receiverName, 'Abebe Kebede');
      expect(result.destinationBank, 'Commercial Bank of Ethiopia');
      expect(result.sourceBank, 'Dashen Bank');
    });

    test('extracts USD currency correctly for dollar account debit and ATM withdrawal', () {
      const msg =
          'Dear customer, your account 2908******812 has been debited with USD 100.00 withdrawn from ATM on 05-05-2024 11:00:00. Ref: ATM123456. Bal: USD 500.00.';

      final result = parser.parse(senderId: 'DASHEN', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 100.00);
      expect(result.currency, 'USD');
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.receiverName, 'Cash / ATM Withdrawal');
    });

    test('extracts counterparty name and intra-bank destination bank', () {
      const msg =
          'Dear Customer, ETB 500.00 debited from account 2908******812 for transfer to MINTESINOT BEKELE on 2024-05-06. Ref: FT998877.';

      final result = parser.parse(senderId: 'DASHEN', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 500.00);
      expect(result.receiverName, 'MINTESINOT BEKELE');
      expect(result.destinationBank, 'Dashen Bank');
    });
  });

  group('DashenParser - Security and Invalid Messages', () {
    test('rejects verification OTP code', () {
      const otpMsg = 'Your Dashen Bank verification OTP is 654321.';

      final result = parser.parse(senderId: 'DashenBank', message: otpMsg);

      expect(result.parsingStatus, ParsingStatus.ignoredOtp);
      expect(result.amount, 0.0);
    });

    test('returns unsupported for invalid text', () {
      const text = 'Welcome to Dashen digital banking experience.';

      final result = parser.parse(senderId: 'DashenBank', message: text);

      expect(result.parsingStatus, ParsingStatus.unsupported);
    });
  });

  group('DashenParser - Transfer To Self Detection (Critical Fix)', () {
    test('detects "NAME has transferred ETB X to your account" as INCOME, not expense', () {
      const msg =
          "Dear Customer, KENENISA JALETO has transferred ETB 8,219.56 to your account '2908*******811' on 16/11/2026 at 12:23:23 PM. Your current balance is ETB 8,274.27. Dashen Bank - Always one step ahead!.";

      final result = parser.parse(senderId: 'DashenBank', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 8219.56);
      expect(result.direction, BankTransactionDirection.income);
      expect(result.senderName, 'KENENISA JALETO');
      expect(result.accountSuffix, '811');
      expect(result.availableBalance, 8274.27);
    });

    test('parses simple debit message correctly as expense', () {
      const msg =
          "Dear Customer, your account '2908*******811' is debited with ETB 265.00 on 14/11/2026 at 01:58:03 PM. Your current balance is ETB 54.71. Dashen Bank - Always one step ahead!";

      final result = parser.parse(senderId: 'DashenBank', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 265.00);
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.accountSuffix, '811');
      expect(result.availableBalance, 54.71);
    });

    test('parses USD withdrawal correctly', () {
      const msg =
          "Dear Customer, you have withdrawn USD 50.00 from your account '2908******812'. Your current balance is USD 50.00. Dashen Bank - Always one step ahead!.";

      final result = parser.parse(senderId: 'DashenBank', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.amount, 50.00);
      expect(result.currency, 'USD');
      expect(result.direction, BankTransactionDirection.expense);
      expect(result.accountSuffix, '812');
      expect(result.receiverName, 'Cash / ATM Withdrawal');
    });

    test('does NOT extract "your" as counterparty name', () {
      const msg =
          "Dear Customer, KENENISA JALETO has transferred ETB 8,219.56 to your account '2908*******811' on 16/11/2026 at 12:23:23 PM. Your current balance is ETB 8,274.27. Dashen Bank - Always one step ahead!.";

      final result = parser.parse(senderId: 'DashenBank', message: msg);

      // The receiver should be "Your Account" (not "your")
      // The sender should be "KENENISA JALETO"
      expect(result.senderOrCounterparty, 'KENENISA JALETO');
      expect(result.senderName, 'KENENISA JALETO');
      expect(result.receiverName, 'Your Account');
    });
  });
}
