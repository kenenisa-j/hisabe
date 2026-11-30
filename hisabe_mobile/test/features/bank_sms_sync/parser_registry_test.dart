import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/parser/parser_registry.dart';

void main() {
  late BankSmsParserRegistry registry;

  setUp(() {
    registry = BankSmsParserRegistry();
  });

  group('BankSmsParserRegistry', () {
    test('routes to CBE parser for CBE sender', () {
      const msg =
          'Dear Customer, your Account 1000*******123 has been Credited with ETB 2,500.00 on 14/05/2024 10:15:30. Ref: FT24135XYZ. Current Balance is ETB 15,200.50.';

      final result = registry.parseSms(senderId: 'CBE', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.bankCode, 'CBE');
      expect(result.amount, 2500.00);
    });

    test('routes to Telebirr parser for 127 sender', () {
      const msg =
          'Dear customer, you have received ETB 500.00 from 251911234567. Your transaction number is CI41XYZ789 on 12/04/2024 14:32. Your current balance is ETB 1,250.00.';

      final result = registry.parseSms(senderId: '127', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.bankCode, 'TELEBIRR');
      expect(result.amount, 500.00);
    });

    test('returns unsupported for completely unknown sender without guessing', () {
      const msg = 'You received 1,000 ETB from someone.';

      final result = registry.parseSms(senderId: 'UNKNOWN_999', message: msg);

      expect(result.parsingStatus, ParsingStatus.unsupported);
      expect(result.bankCode, 'UNKNOWN');
      expect(result.amount, 0.0);
    });

    test('does not route Dashen transfer mentioning CBE to CBE parser', () {
      const msg =
          'Dear customer, your account 2908******812 has been debited with ETB 1,500.00 transferred to CBE account 1000123456789 on 05-05-2024. Ref: FT260718. Current Bal: ETB 8,500.00.';

      // When sender is DASHEN, it MUST route to DashenParser, not CbeParser
      final result = registry.parseSms(senderId: 'DASHEN', message: msg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.bankCode, 'DASHEN');
      expect(result.bankName, 'Dashen Bank');
      expect(result.destinationBank, 'Commercial Bank of Ethiopia');
    });

    test('contains all 15 Ethiopian bank profiles and parsers', () {
      final profiles = registry.getAllProfiles();
      final codes = profiles.map((p) => p.code).toSet();

      final expectedBanks = [
        'CBE', 'BOA', 'DASHEN', 'AWASH', 'OROMIA', 'TELEBIRR',
        'WEGAGEN', 'HIBRET', 'NIB', 'ZEMEN', 'BERHAN', 'SIINQEE',
        'ENAT', 'BUNNA', 'TSEDAY',
      ];

      for (final bank in expectedBanks) {
        expect(codes.contains(bank), isTrue, reason: 'Expected $bank profile to be registered');
      }
    });

    test('StandardBankParser parses any registered Ethiopian bank with counterparty & destination bank', () {
      const wegagenMsg =
          'Dear Customer, your account 0987******321 has been debited with ETB 2,400.00 transferred to Abebe Kebede at CBE on 01/06/2024. Ref: WGN12345. Bal: ETB 7,600.00.';

      final result = registry.parseSms(senderId: 'WEGAGEN', message: wegagenMsg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.bankCode, 'WEGAGEN');
      expect(result.bankName, 'Wegagen Bank');
      expect(result.amount, 2400.00);
      expect(result.receiverName, 'Abebe Kebede');
      expect(result.destinationBank, 'Commercial Bank of Ethiopia');
      expect(result.sourceBank, 'Wegagen Bank');
    });

    test('StandardBankParser handles USD foreign currency account debits', () {
      const hibretUsdMsg =
          'Dear Customer, your account 1122******445 has been debited with USD 250.00 withdrawn from ATM on 02/06/2024. Ref: HBR9988. Bal: USD 1,750.00.';

      final result = registry.parseSms(senderId: 'HIBRET', message: hibretUsdMsg);

      expect(result.parsingStatus, ParsingStatus.parsed);
      expect(result.bankCode, 'HIBRET');
      expect(result.amount, 250.00);
      expect(result.currency, 'USD');
      expect(result.receiverName, 'Cash / ATM Withdrawal');
    });
  });
}
