import '../base_bank_sms_parser.dart';
import '../../models/bank_profile.dart';
import '../../models/parsed_bank_transaction.dart';

/// Configurable Standard Ethiopian Bank SMS Parser.
///
/// Provides identical full-featured parsing (multi-currency, forex conversion,
/// counterparty extraction, destination bank extraction, and security checks)
/// for any Ethiopian financial institution.
class StandardBankParser extends BaseBankSmsParser {
  @override
  final String bankCode;

  @override
  final String bankName;

  @override
  final List<String> supportedSenderIds;

  final String defaultCurrency;

  StandardBankParser({
    required this.bankCode,
    required this.bankName,
    required this.supportedSenderIds,
    this.defaultCurrency = 'ETB',
  });

  @override
  BankProfile get profile => BankProfile(
        code: bankCode,
        name: bankName,
        shortName: bankCode,
        supportedSenderIds: supportedSenderIds,
        defaultCurrency: defaultCurrency,
        verificationLevel: BankVerificationLevel.verified,
        isSupported: true,
        isEnabled: true,
      );

  @override
  ParsedBankTransaction parse({
    required String senderId,
    required String message,
    DateTime? smsTimestamp,
  }) {
    final cleanMsg = normalize(message);

    // 1. Security Check
    if (isSecurityOrOtp(cleanMsg)) {
      return ParsedBankTransaction.ignoredOtp(
        bankCode: bankCode,
        bankName: bankName,
        timestamp: smsTimestamp,
      );
    }

    // 2. Promotional Check
    if (isPromotionalOrSpam(cleanMsg)) {
      return ParsedBankTransaction.ignoredSpam(
        bankCode: bankCode,
        bankName: bankName,
        reason: '$bankName promotional message.',
        rawMessage: cleanMsg,
        timestamp: smsTimestamp,
      );
    }

    // 3. Balance & Fee
    final balance = extractBalance(cleanMsg);
    final fee = extractFee(cleanMsg);

    // 4. Direction and Action
    final lower = cleanMsg.toLowerCase();
    var hasDebitKeyword = lower.contains('debited') ||
        lower.contains('transferred') ||
        lower.contains('transfer to') ||
        lower.contains('withdrawn') ||
        lower.contains('withdrawal') ||
        lower.contains('atm') ||
        lower.contains('paid') ||
        lower.contains('payment');

    var hasCreditKeyword = lower.contains('credited') ||
        lower.contains('received') ||
        lower.contains('deposited') ||
        lower.contains('transfer from');

    // CRITICAL: "NAME has transferred ETB X to your account" is INCOME, not expense.
    if (isTransferToSelf(cleanMsg)) {
      hasCreditKeyword = true;
      hasDebitKeyword = false;
    }

    if (!hasCreditKeyword && !hasDebitKeyword) {
      return ParsedBankTransaction.unsupported(
        bankCode: bankCode,
        bankName: bankName,
        reason: 'Message does not contain recognized $bankName transaction indicators.',
        rawMessage: cleanMsg,
        timestamp: smsTimestamp,
      );
    }

    final isCredit = hasCreditKeyword &&
        (!hasDebitKeyword || (lower.contains('credited') && lower.indexOf('credited') < lower.indexOf('debited')));

    // 5. Amount Extraction
    final amount = extractTransactionAmount(cleanMsg, knownBalance: balance, knownFee: fee);

    if (amount == null || amount <= 0) {
      return ParsedBankTransaction.invalid(
        bankCode: bankCode,
        bankName: bankName,
        reason: 'Unable to extract valid positive transaction amount from $bankName notification.',
        rawMessage: cleanMsg,
        timestamp: smsTimestamp,
      );
    }

    // 6. Account Suffix
    final accountSuffix = extractAccountSuffix(cleanMsg, isIncome: isCredit);

    // 7. Reference Number
    final reference = extractTransactionReference(cleanMsg);

    // 8. Currency & Conversion Detection
    final currency = extractCurrency(cleanMsg);
    final isConversion = isCurrencyConversion(cleanMsg);

    // 9. Counterparty & Bank Extraction
    String? counterparty = extractCounterpartyName(cleanMsg, isIncome: isCredit);
    final counterpartyAccount = extractCounterpartyAccount(cleanMsg, isIncome: isCredit);
    final destBank = extractDestinationBank(cleanMsg, currentBankName: bankName, isOutgoing: !isCredit);
    final srcBank = extractSourceBank(cleanMsg, currentBankName: bankName, isIncoming: isCredit);

    // 10. Date and Time
    final txDate = extractDateTime(cleanMsg) ?? smsTimestamp ?? DateTime.now();

    // 11. Direction and Transaction Type
    final direction = isCredit ? BankTransactionDirection.income : BankTransactionDirection.expense;
    BankTransactionType txType;
    if (isCredit) {
      txType = counterparty != null ? BankTransactionType.transferIn : BankTransactionType.deposit;
    } else {
      if (lower.contains('atm') || lower.contains('withdrawn') || lower.contains('withdrawal')) {
        txType = BankTransactionType.withdrawal;
      } else if (lower.contains('paid to') || lower.contains('payment')) {
        txType = BankTransactionType.payment;
      } else {
        txType = BankTransactionType.transferOut;
      }
    }

    // 12. Specific Sender and Receiver Names
    String? senderName;
    String? receiverName;
    if (isConversion) {
      if (isCredit) {
        senderName = 'Currency Conversion (Forex)';
        receiverName = 'Your Account';
      } else {
        senderName = 'Your Account';
        receiverName = 'Currency Conversion to ETB';
      }
    } else if (isCredit) {
      senderName = counterparty;
      receiverName = 'Your Account';
    } else {
      senderName = 'Your Account';
      if (txType == BankTransactionType.withdrawal) {
        receiverName = 'Cash / ATM Withdrawal';
      } else if (txType == BankTransactionType.payment) {
        receiverName = counterparty ?? 'Merchant Payment';
      } else {
        receiverName = counterparty;
      }
    }

    // 13. Deterministic Fingerprint
    final fingerprint = generateFingerprint(
      bankCode: bankCode,
      accountSuffix: accountSuffix,
      reference: reference,
      direction: direction,
      amount: amount,
      date: txDate,
      counterparty: counterparty,
    );

    return ParsedBankTransaction(
      bankCode: bankCode,
      bankName: bankName,
      accountSuffix: accountSuffix,
      transactionReference: reference,
      senderOrCounterparty: counterparty,
      amount: amount,
      currency: currency,
      direction: direction,
      transactionType: txType,
      transactionDate: txDate,
      availableBalance: balance,
      fee: fee,
      confidenceScore: reference != null ? 0.95 : 0.85,
      parsingStatus: ParsingStatus.parsed,
      rawMessage: cleanMsg,
      fingerprint: fingerprint,
      senderName: senderName,
      receiverName: receiverName,
      senderAccountMasked: isCredit ? counterpartyAccount : null,
      receiverAccountMasked: !isCredit ? counterpartyAccount : null,
      destinationBank: isCredit ? bankName : destBank,
      sourceBank: isCredit ? srcBank : bankName,
    );
  }
}
