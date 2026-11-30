import '../models/bank_profile.dart';
import '../models/parsed_bank_transaction.dart';

/// Common contract for all bank and mobile money SMS parsers in HISABE.
///
/// Every financial institution implementation must adhere to this contract.
/// Concrete parsers must be provider-independent and extensible.
abstract class BankSmsParser {
  /// Unique uppercase identifier for the bank/provider (e.g., 'CBE', 'BOA', 'TELEBIRR')
  String get bankCode;

  /// Full display name of the provider
  String get bankName;

  /// List of verified sender IDs (case-insensitive) used by the bank SMS gateway
  List<String> get supportedSenderIds;

  /// Associated profile metadata
  BankProfile get profile;

  /// Quickly tests if this parser claims ownership of the given sender ID or message header
  bool canParse(String senderId, String message);

  /// Executes safe parsing and returns a structured [ParsedBankTransaction].
  ///
  /// Never throws an unhandled exception: errors must return a [ParsedBankTransaction.invalid]
  /// or [ParsedBankTransaction.unsupported] result.
  /// If the message is an OTP, PIN, or verification code, it MUST return [ParsedBankTransaction.ignoredOtp].
  ParsedBankTransaction parse({
    required String senderId,
    required String message,
    DateTime? smsTimestamp,
  });
}
