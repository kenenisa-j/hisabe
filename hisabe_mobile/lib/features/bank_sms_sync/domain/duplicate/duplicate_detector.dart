import '../models/parsed_bank_transaction.dart';

/// Result of checking whether a parsed transaction is a duplicate
class DuplicateCheckResult {
  final bool isDuplicate;
  final bool isExactMatch;
  final bool isUncertainMatch;
  final String? matchedReference;
  final String? matchedFingerprint;
  final String reason;

  const DuplicateCheckResult({
    required this.isDuplicate,
    required this.isExactMatch,
    required this.isUncertainMatch,
    this.matchedReference,
    this.matchedFingerprint,
    required this.reason,
  });

  factory DuplicateCheckResult.none() {
    return const DuplicateCheckResult(
      isDuplicate: false,
      isExactMatch: false,
      isUncertainMatch: false,
      reason: 'No duplicate detected.',
    );
  }

  factory DuplicateCheckResult.exactReference({
    required String reference,
    required String bankCode,
    String? accountSuffix,
  }) {
    return DuplicateCheckResult(
      isDuplicate: true,
      isExactMatch: true,
      isUncertainMatch: false,
      matchedReference: reference,
      reason: 'Exact transaction reference "$reference" already recorded for bank $bankCode.',
    );
  }

  factory DuplicateCheckResult.fingerprintMatch({
    required String fingerprint,
    required String reason,
  }) {
    return DuplicateCheckResult(
      isDuplicate: true,
      isExactMatch: false,
      isUncertainMatch: true,
      matchedFingerprint: fingerprint,
      reason: reason,
    );
  }
}

/// Robust Duplicate Detection Engine.
///
/// Prevents the same bank transaction from being recorded twice using:
/// 1. Primary identity: Bank + Account + Reference
/// 2. Multi-factor fallback fingerprint when reference is absent
/// 3. Review state for uncertain matches
/// (Explicitly avoids using amount and date alone).
class DuplicateDetector {
  final Set<String> _recordedReferences = {};
  final Set<String> _recordedFingerprints = {};

  /// Clears in-memory cache
  void clear() {
    _recordedReferences.clear();
    _recordedFingerprints.clear();
  }

  /// Registers an already existing transaction's identity
  void registerRecordedTransaction({
    required String bankCode,
    String? accountSuffix,
    String? reference,
    String? fingerprint,
  }) {
    if (reference != null && reference.trim().isNotEmpty) {
      final key = _buildReferenceKey(bankCode, accountSuffix, reference.trim());
      _recordedReferences.add(key);
    }
    if (fingerprint != null && fingerprint.trim().isNotEmpty) {
      _recordedFingerprints.add(fingerprint.trim());
    }
  }

  /// Bulk register recorded transactions from database / API
  void registerAll(Iterable<ParsedBankTransaction> transactions) {
    for (final tx in transactions) {
      registerRecordedTransaction(
        bankCode: tx.bankCode,
        accountSuffix: tx.accountSuffix,
        reference: tx.transactionReference,
        fingerprint: tx.fingerprint,
      );
    }
  }

  /// Evaluates whether a [ParsedBankTransaction] is already recorded or pending
  DuplicateCheckResult checkDuplicate(ParsedBankTransaction tx) {
    // 1. Check exact reference match (Preferred Unique Identity: Bank + Account + Reference)
    if (tx.transactionReference != null && tx.transactionReference!.trim().isNotEmpty) {
      final refKey = _buildReferenceKey(
        tx.bankCode,
        tx.accountSuffix,
        tx.transactionReference!.trim(),
      );

      if (_recordedReferences.contains(refKey)) {
        return DuplicateCheckResult.exactReference(
          reference: tx.transactionReference!,
          bankCode: tx.bankCode,
          accountSuffix: tx.accountSuffix,
        );
      }
    }

    // 2. Check deterministic multi-factor fingerprint match
    if (tx.fingerprint.isNotEmpty && _recordedFingerprints.contains(tx.fingerprint)) {
      return DuplicateCheckResult.fingerprintMatch(
        fingerprint: tx.fingerprint,
        reason: 'Identical bank transaction fingerprint detected (Bank: ${tx.bankCode}, '
            'Amount: ${tx.amount} ${tx.currency}, Direction: ${tx.direction.name}). Requires review.',
      );
    }

    return DuplicateCheckResult.none();
  }

  String _buildReferenceKey(String bankCode, String? accountSuffix, String reference) {
    return '${bankCode.toUpperCase()}:${accountSuffix ?? "NA"}:${reference.toUpperCase()}';
  }
}
