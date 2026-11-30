import '../models/parsed_bank_transaction.dart';
import '../models/registered_bank_account.dart';

/// Result of attempting to match a parsed SMS transaction to a user's registered bank accounts
class AccountMatchResult {
  final bool isMatched;
  final RegisteredBankAccount? matchedAccount;
  final String? failureReason;

  const AccountMatchResult._({
    required this.isMatched,
    this.matchedAccount,
    this.failureReason,
  });

  factory AccountMatchResult.success(RegisteredBankAccount account) {
    return AccountMatchResult._(
      isMatched: true,
      matchedAccount: account,
    );
  }

  factory AccountMatchResult.unmatched(String reason) {
    return AccountMatchResult._(
      isMatched: false,
      failureReason: reason,
    );
  }
}

/// Strict Account Matcher Engine
///
/// Rules:
/// 1. Only process a transaction if it can confidently match the incoming SMS
///    to one of the user's explicitly enabled registered bank accounts.
/// 2. Matching strictly uses Bank Code + Account Suffix / Masked Identifier.
/// 3. Never infer the account from the amount or transaction date alone.
/// 4. If the SMS does not contain enough information to identify the registered account,
///    do not import it automatically.
class AccountMatcher {
  /// Matches a parsed transaction against the user's registered bank accounts.
  static AccountMatchResult match({
    required ParsedBankTransaction transaction,
    required List<RegisteredBankAccount> registeredAccounts,
  }) {
    // 1. Filter to active monitoring accounts matching the bank code
    final sameBankAccounts = registeredAccounts
        .where((a) =>
            a.isMonitoringEnabled &&
            a.bankCode.toUpperCase() == transaction.bankCode.toUpperCase())
        .toList();

    if (sameBankAccounts.isEmpty) {
      return AccountMatchResult.unmatched(
        'No active registered account found for provider ${transaction.bankName} (${transaction.bankCode}).',
      );
    }

    // 2. Strict Currency Disambiguation:
    // User can have separate ETB and foreign currency (USD, EUR, GBP) accounts at the same bank.
    final activeBankAccounts = sameBankAccounts
        .where((a) => a.currency.toUpperCase() == transaction.currency.toUpperCase())
        .toList();

    if (activeBankAccounts.isEmpty) {
      return AccountMatchResult.unmatched(
        'Account currency mismatch: transaction is in ${transaction.currency}, but registered ${transaction.bankName} account(s) are in ${sameBankAccounts.map((a) => a.currency).toSet().join(", ")}.',
      );
    }

    // 3. Strict suffix matching against registered accounts when account suffix is present
    // Ethiopian banks (e.g. Dashen '2908*******811') often mask accounts down to the last 3 digits ('811'),
    // while users register 4 digits ('4811') or their full account number.
    // If either has at least 3 digits and one ends with the other, it is a confident match.
    final txSuffix = transaction.accountSuffix?.trim();
    if (txSuffix != null && txSuffix.isNotEmpty) {
      final matchingAccounts = activeBankAccounts.where((a) {
        final regSuffix = a.accountSuffix.trim();
        // Exact match always wins
        if (txSuffix == regSuffix) return true;

        // When both suffixes have at least 3 digits, match if one ends with the other
        // (e.g. registered '4811' ends with SMS '811', or SMS '29084811' ends with registered '4811')
        if (txSuffix.length >= 3 && regSuffix.length >= 3) {
          return txSuffix.endsWith(regSuffix) || regSuffix.endsWith(txSuffix);
        }

        // Masked identifier match (* or x)
        final regHasMask = regSuffix.contains(RegExp(r'[*xX]'));
        final txHasMask = txSuffix.contains(RegExp(r'[*xX]'));
        if (regHasMask || txHasMask) {
          return txSuffix.endsWith(regSuffix) || regSuffix.endsWith(txSuffix);
        }

        return false;
      }).toList();

      if (matchingAccounts.isNotEmpty) {
        if (matchingAccounts.length > 1) {
          return AccountMatchResult.unmatched(
            'Ambiguous match: multiple registered accounts share suffix ***$txSuffix (${transaction.currency}).',
          );
        }
        return AccountMatchResult.success(matchingAccounts.first);
      }

      // 3b. Fallback: Check if the raw SMS message explicitly contains the registered account suffix
      // (Handles multi-account SMS notifications where both sender and receiver accounts appear in the text)
      if (transaction.rawMessage != null) {
        final raw = transaction.rawMessage!;
        final rawMatching = activeBankAccounts.where((a) {
          final regSuffix = a.accountSuffix.trim();
          if (regSuffix.length >= 3 && raw.contains(regSuffix)) {
            return true;
          }
          return false;
        }).toList();

        if (rawMatching.length == 1) {
          return AccountMatchResult.success(rawMatching.first);
        }
      }

      return AccountMatchResult.unmatched(
        'Account suffix ***$txSuffix does not match any of your registered ${transaction.bankName} (${transaction.currency}) accounts.',
      );
    }

    // 4. Mobile Money Wallets (Telebirr):
    // In mobile money wallets (Telebirr), outgoing notifications (transfers, payments, airtime)
    // are delivered directly to the user's phone SIM without repeating the user's own phone number in the text.
    if (transaction.bankCode.toUpperCase() == 'TELEBIRR' && activeBankAccounts.length == 1) {
      return AccountMatchResult.success(activeBankAccounts.first);
    }

    return AccountMatchResult.unmatched(
      'SMS does not contain an account number or suffix to identify a registered account.',
    );
  }
}
