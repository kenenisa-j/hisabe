import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/validation/sms_transaction_validator.dart';

void main() {
  group('SmsTransactionValidator', () {
    final validTx = ParsedBankTransaction(
      bankCode: 'CBE',
      bankName: 'Commercial Bank of Ethiopia',
      amount: 1200.0,
      currency: 'ETB',
      direction: BankTransactionDirection.income,
      transactionType: BankTransactionType.deposit,
      transactionDate: DateTime.now().subtract(const Duration(hours: 1)),
      confidenceScore: 0.95,
      parsingStatus: ParsingStatus.parsed,
      fingerprint: 'CBE:NA:income:1200.00:2024-05-14-10:00:NA',
    );

    test('validates authentic well-formed transaction', () {
      final res = SmsTransactionValidator.validate(validTx);
      expect(res.isValid, isTrue);
      expect(res.errors, isEmpty);
    });

    test('fails on zero or negative amounts', () {
      final zeroTx = validTx.copyWith(amount: 0.0);
      final res = SmsTransactionValidator.validate(zeroTx);

      expect(res.isValid, isFalse);
      expect(res.errors.any((e) => e.contains('at least')), isTrue);
    });

    test('fails when direction is unknown', () {
      final unknownTx = validTx.copyWith(direction: BankTransactionDirection.unknown);
      final res = SmsTransactionValidator.validate(unknownTx);

      expect(res.isValid, isFalse);
      expect(res.errors.any((e) => e.contains('direction')), isTrue);
    });

    test('fails when transaction date is in the far future', () {
      final futureTx = validTx.copyWith(
        transactionDate: DateTime.now().add(const Duration(days: 5)),
      );
      final res = SmsTransactionValidator.validate(futureTx);

      expect(res.isValid, isFalse);
      expect(res.errors.any((e) => e.contains('future')), isTrue);
    });

    test('fails when parsing status is not parsed', () {
      final invalidStatusTx = validTx.copyWith(parsingStatus: ParsingStatus.invalid);
      final res = SmsTransactionValidator.validate(invalidStatusTx);

      expect(res.isValid, isFalse);
    });
  });
}
