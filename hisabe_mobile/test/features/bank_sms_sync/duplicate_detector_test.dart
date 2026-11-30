import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/duplicate/duplicate_detector.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';

void main() {
  late DuplicateDetector detector;

  setUp(() {
    detector = DuplicateDetector();
  });

  group('DuplicateDetector', () {
    final baseTx = ParsedBankTransaction(
      bankCode: 'CBE',
      bankName: 'Commercial Bank of Ethiopia',
      accountSuffix: '123',
      transactionReference: 'FT24135XYZ',
      amount: 1500.0,
      direction: BankTransactionDirection.income,
      transactionType: BankTransactionType.deposit,
      transactionDate: DateTime(2024, 5, 14, 10, 0, 0),
      confidenceScore: 0.95,
      parsingStatus: ParsingStatus.parsed,
      fingerprint: 'CBE:123:income:1500.00:2024-05-14-10:00:JOHN',
    );

    test('flags duplicate when identical transaction reference exists', () {
      detector.registerRecordedTransaction(
        bankCode: 'CBE',
        accountSuffix: '123',
        reference: 'FT24135XYZ',
      );

      final check = detector.checkDuplicate(baseTx);

      expect(check.isDuplicate, isTrue);
      expect(check.isExactMatch, isTrue);
      expect(check.matchedReference, 'FT24135XYZ');
    });

    test('allows transaction when reference is different', () {
      detector.registerRecordedTransaction(
        bankCode: 'CBE',
        accountSuffix: '123',
        reference: 'DIFFERENT_REF_999',
      );

      final check = detector.checkDuplicate(baseTx);

      expect(check.isDuplicate, isFalse);
    });

    test('detects duplicate via deterministic fingerprint when reference is absent', () {
      final txWithoutRef = baseTx.copyWith(transactionReference: null);

      detector.registerRecordedTransaction(
        bankCode: 'CBE',
        accountSuffix: '123',
        fingerprint: 'CBE:123:income:1500.00:2024-05-14-10:00:JOHN',
      );

      final check = detector.checkDuplicate(txWithoutRef);

      expect(check.isDuplicate, isTrue);
      expect(check.isUncertainMatch, isTrue);
      expect(check.matchedFingerprint, isNotNull);
    });
  });
}
