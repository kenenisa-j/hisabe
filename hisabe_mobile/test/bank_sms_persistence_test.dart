import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/duplicate/duplicate_detector.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/matching/account_matcher.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/parsed_bank_transaction.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/models/registered_bank_account.dart';
import 'package:hisabe_mobile/features/bank_sms_sync/domain/parser/parser_registry.dart';

void main() {
  group('Bank SMS Review Persistence & Matching', () {
    test('ParsedBankTransaction serializes and restores reviewStatus durably', () {
      final tx = ParsedBankTransaction(
        bankCode: 'CBE',
        bankName: 'Commercial Bank of Ethiopia',
        accountSuffix: '1234',
        transactionReference: 'FT24001XYZ',
        amount: 2000.0,
        currency: 'ETB',
        direction: BankTransactionDirection.income,
        transactionType: BankTransactionType.transferIn,
        transactionDate: DateTime(2026, 11, 28, 10, 30),
        confidenceScore: 0.95,
        parsingStatus: ParsingStatus.parsed,
        fingerprint: 'cbe_1234_2000_ft24001xyz',
        reviewStatus: SmsReviewStatus.needsReview,
      );

      final encoded = jsonEncode([tx.toJson()]);
      final decodedList = (jsonDecode(encoded) as List<dynamic>)
          .map((e) => ParsedBankTransaction.fromJson(e as Map<String, dynamic>))
          .toList();

      expect(decodedList.length, 1);
      expect(decodedList.first.fingerprint, tx.fingerprint);
      expect(decodedList.first.reviewStatus, SmsReviewStatus.needsReview);
      expect(decodedList.first.amount, 2000.0);

      final confirmed = decodedList.first.copyWith(reviewStatus: SmsReviewStatus.confirmed);
      final redecoded = ParsedBankTransaction.fromJson(confirmed.toJson());
      expect(redecoded.reviewStatus, SmsReviewStatus.confirmed);

      final rejected = decodedList.first.copyWith(reviewStatus: SmsReviewStatus.rejected);
      final redecodedRejected = ParsedBankTransaction.fromJson(rejected.toJson());
      expect(redecodedRejected.reviewStatus, SmsReviewStatus.rejected);
    });

    test('DuplicateDetector prevents duplicate processing of same reference/fingerprint', () {
      final detector = DuplicateDetector();
      final tx = ParsedBankTransaction(
        bankCode: 'CBE',
        bankName: 'Commercial Bank of Ethiopia',
        accountSuffix: '5678',
        transactionReference: 'REF999',
        amount: 500.0,
        currency: 'ETB',
        direction: BankTransactionDirection.expense,
        transactionType: BankTransactionType.transferOut,
        transactionDate: DateTime(2026, 11, 28, 12, 0),
        confidenceScore: 0.9,
        parsingStatus: ParsingStatus.parsed,
        fingerprint: 'fp_ref999',
      );

      expect(detector.checkDuplicate(tx).isDuplicate, false);

      detector.registerRecordedTransaction(
        bankCode: 'CBE',
        accountSuffix: '5678',
        reference: 'REF999',
        fingerprint: 'fp_ref999',
      );

      final secondCheck = detector.checkDuplicate(tx);
      expect(secondCheck.isDuplicate, true);
    });

    test('AccountMatcher does not auto-assign unregistered or disabled accounts', () {
      final disabledAccount = RegisteredBankAccount.create(
        id: 'acc-1',
        accountDisplayName: 'CBE Salary',
        bankCode: 'CBE',
        bankName: 'Commercial Bank of Ethiopia',
        rawAccountInput: '1000123451234',
        currency: 'ETB',
        hisabeAccountId: 'acc-1',
        hisabeAccountName: 'CBE Salary',
        isMonitoringEnabled: false,
      );

      final tx = ParsedBankTransaction(
        bankCode: 'CBE',
        bankName: 'Commercial Bank of Ethiopia',
        accountSuffix: '1234',
        amount: 2000.0,
        currency: 'ETB',
        direction: BankTransactionDirection.income,
        transactionType: BankTransactionType.deposit,
        transactionDate: DateTime(2026, 11, 28),
        confidenceScore: 0.9,
        parsingStatus: ParsingStatus.parsed,
        fingerprint: 'fp_disabled',
      );

      final result = AccountMatcher.match(
        transaction: tx,
        registeredAccounts: [disabledAccount],
      );
      expect(result.isMatched, false);
    });

    test('BankSmsParserRegistry ignores OTP messages', () {
      final registry = BankSmsParserRegistry();
      final parsed = registry.parseSms(
        senderId: 'CBE',
        message: 'Your OTP verification code is 482910. Do not share it with anyone.',
        timestamp: DateTime(2026, 11, 28),
      );
      expect(parsed.parsingStatus, isNot(ParsingStatus.parsed));
    });
  });
}
