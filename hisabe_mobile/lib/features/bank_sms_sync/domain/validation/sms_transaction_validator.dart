import '../models/parsed_bank_transaction.dart';

/// Validation result for financial integrity checks on detected bank transactions
class SmsTransactionValidationResult {
  final bool isValid;
  final List<String> errors;

  const SmsTransactionValidationResult({
    required this.isValid,
    required this.errors,
  });

  factory SmsTransactionValidationResult.success() {
    return const SmsTransactionValidationResult(isValid: true, errors: []);
  }

  factory SmsTransactionValidationResult.failure(List<String> errors) {
    return SmsTransactionValidationResult(isValid: false, errors: errors);
  }
}

/// Validates financial constraints on transactions extracted from SMS alerts
class SmsTransactionValidator {
  static const double minAmount = 0.01;
  static const double maxAmount = 100000000.0; // 100M ETB sanity ceiling

  /// Validates a parsed bank transaction before it can be confirmed or saved
  static SmsTransactionValidationResult validate(ParsedBankTransaction tx) {
    final errors = <String>[];

    // 1. Parsing Status
    if (tx.parsingStatus != ParsingStatus.parsed) {
      errors.add('Transaction was not successfully parsed (status: ${tx.parsingStatus.name}).');
    }

    // 2. Amount Validation
    if (tx.amount < minAmount) {
      errors.add('Transaction amount must be at least $minAmount.');
    } else if (tx.amount > maxAmount) {
      errors.add('Transaction amount exceeds plausible limits ($maxAmount).');
    }

    // 3. Currency Validation
    final validCurrencies = {'ETB', 'USD', 'EUR', 'GBP'};
    if (!validCurrencies.contains(tx.currency.toUpperCase())) {
      errors.add('Currency "${tx.currency}" is not supported.');
    }

    // 4. Direction Validation
    if (tx.direction == BankTransactionDirection.unknown) {
      errors.add('Transaction direction could not be determined.');
    }

    // 5. Date Validation (Check against clock drift: allow max 24 hours in future)
    final now = DateTime.now();
    final maxFutureDate = now.add(const Duration(hours: 24));
    final minPastDate = now.subtract(const Duration(days: 365 * 5));

    if (tx.transactionDate.isAfter(maxFutureDate)) {
      errors.add('Transaction date cannot be in the future.');
    } else if (tx.transactionDate.isBefore(minPastDate)) {
      errors.add('Transaction date is older than 5 years.');
    }

    // 6. Provider Code
    if (tx.bankCode.trim().isEmpty) {
      errors.add('Provider bank code is missing.');
    }

    return errors.isEmpty
        ? SmsTransactionValidationResult.success()
        : SmsTransactionValidationResult.failure(errors);
  }
}
