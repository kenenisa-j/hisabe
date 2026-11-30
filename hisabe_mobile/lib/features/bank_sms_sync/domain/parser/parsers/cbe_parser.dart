import '../base_bank_sms_parser.dart';
import '../../models/bank_profile.dart';
import '../../models/parsed_bank_transaction.dart';

/// Commercial Bank of Ethiopia (CBE) SMS Parser
///
/// Parses authentic transaction notifications from CBE (Sender IDs: CBE, CBETXN, 889).
/// Explicitly handles Credit, Debit, Transfers, ATM withdrawals, and ignores OTPs/Spam.
class CbeParser extends BaseBankSmsParser {
  @override
  String get bankCode => 'CBE';

  @override
  String get bankName => 'Commercial Bank of Ethiopia';

  @override
  List<String> get supportedSenderIds => const [
        'CBE',
        'CBETXN',
        'Commercial Bank of Ethiopia',
        '889',
        '8r8',
        '8R8',
      ];

  @override
  BankProfile get profile => const BankProfile(
        code: 'CBE',
        name: 'Commercial Bank of Ethiopia',
        shortName: 'CBE',
        supportedSenderIds: ['CBE', 'CBETXN', 'Commercial Bank of Ethiopia', '889', '8r8', '8R8'],
        defaultCurrency: 'ETB',
        verificationLevel: BankVerificationLevel.verified,
        isSupported: true,
        isEnabled: true,
        website: 'https://www.combanketh.et',
        note: 'Official CBE SMS format verified with live transaction notifications.',
      );

  @override
  ParsedBankTransaction parse({
    required String senderId,
    required String message,
    DateTime? smsTimestamp,
  }) {
    final cleanMsg = normalize(message);

    // 1. Security Check: Never collect OTPs, passwords, or verification codes
    if (isSecurityOrOtp(cleanMsg)) {
      return ParsedBankTransaction.ignoredOtp(
        bankCode: bankCode,
        bankName: bankName,
        timestamp: smsTimestamp,
      );
    }

    // 2. Promotional / Spam Check
    if (isPromotionalOrSpam(cleanMsg)) {
      return ParsedBankTransaction.ignoredSpam(
        bankCode: bankCode,
        bankName: bankName,
        reason: 'CBE promotional or marketing message.',
        rawMessage: cleanMsg,
        timestamp: smsTimestamp,
      );
    }

    // 3. Extract Balance and Fee first (helps disambiguate transaction amount)
    final balance = extractBalance(cleanMsg);
    final fee = extractFee(cleanMsg);

    // 4. Direction and Action Detection
    final lower = cleanMsg.toLowerCase();
    var hasDebitKeyword = lower.contains('debited') ||
        lower.contains('transferred') ||
        lower.contains('transfer to') ||
        lower.contains('transfer of') ||
        lower.contains('withdrawn') ||
        lower.contains('withdrawal') ||
        lower.contains('atm') ||
        lower.contains('paid') ||
        lower.contains('payment') ||
        lower.contains('purchase') ||
        lower.contains('deducted');

    var hasCreditKeyword = lower.contains('credited') ||
        lower.contains('has received') ||
        lower.contains('received') ||
        lower.contains('deposited') ||
        lower.contains('deposit') ||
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
        reason: 'Message does not contain recognized CBE debit/credit transaction indicators.',
        rawMessage: cleanMsg,
        timestamp: smsTimestamp,
      );
    }

    final isCredit = hasCreditKeyword &&
        (!hasDebitKeyword || (lower.contains('credited') && lower.indexOf('credited') < lower.indexOf('debited')));

    // 5. Transaction Amount Extraction
    final amount = extractTransactionAmount(cleanMsg, knownBalance: balance, knownFee: fee);

    if (amount == null || amount <= 0) {
      return ParsedBankTransaction.invalid(
        bankCode: bankCode,
        bankName: bankName,
        reason: 'Unable to extract valid positive transaction amount from CBE message.',
        rawMessage: cleanMsg,
        timestamp: smsTimestamp,
      );
    }

    // 6. Account Identifier Extraction (masked or last 3-4 digits, prioritized by role)
    final accountSuffix = extractAccountSuffix(cleanMsg, isIncome: isCredit);

    // 7. Transaction Reference Extraction
    final reference = extractTransactionReference(cleanMsg);

    // 8. Counterparty & Bank Extraction
    String? counterparty = extractCounterpartyName(cleanMsg, isIncome: isCredit);

    // Direct CBE parenthesized name fallback: "to/from account 1********XXXX (PERSON NAME)"
    if (counterparty == null) {
      if (isCredit) {
        final m = RegExp(r'\bfrom\s+(?:account\s+|acct\s+)?[0-9*xX\s-]+\s*\(([^)]+)\)', caseSensitive: false).firstMatch(cleanMsg);
        if (m != null) counterparty = extractPersonName(m.group(1));
      } else {
        final m = RegExp(r'\bto\s+(?:account\s+|acct\s+)?[0-9*xX\s-]+\s*\(([^)]+)\)', caseSensitive: false).firstMatch(cleanMsg);
        if (m != null) counterparty = extractPersonName(m.group(1));
      }
    }

    String? destAccount = extractCounterpartyAccount(cleanMsg, isIncome: isCredit);
    String? destBank = extractDestinationBank(cleanMsg, currentBankName: bankName, isOutgoing: !isCredit);
    String? srcBank = extractSourceBank(cleanMsg, currentBankName: bankName, isIncoming: isCredit);

    // Fallback: Check destination bank line pattern e.g. "destination: Dashen Bank"
    final destBankMatch = RegExp(r'(?:destination|dest\s*bank|at)\s*[:=-]?\s*([A-Za-z\s]+?(?:Bank|Coop|Amole|telebirr))(?:\s*([0-9*]+))?', caseSensitive: false).firstMatch(cleanMsg);
    if (destBankMatch != null) {
      destBank ??= destBankMatch.group(1)?.trim();
      destAccount ??= destBankMatch.group(2)?.trim();
    }

    // 9. Date and Time Extraction
    final txDate = extractDateTime(cleanMsg) ?? smsTimestamp ?? DateTime.now();

    // 10. Direction and Transaction Type
    final direction = isCredit ? BankTransactionDirection.income : BankTransactionDirection.expense;
    BankTransactionType txType;
    if (isCredit) {
      txType = counterparty != null ? BankTransactionType.transferIn : BankTransactionType.deposit;
    } else {
      if (lower.contains('atm') || lower.contains('withdrawn') || lower.contains('withdrawal')) {
        txType = BankTransactionType.withdrawal;
      } else if (lower.contains('transfer') || counterparty != null) {
        txType = BankTransactionType.transferOut;
      } else {
        txType = BankTransactionType.payment;
      }
    }

    // 11. Currency Conversion & Counterparty Roles
    final isConversion = isCurrencyConversion(cleanMsg);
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

    // 12. Deterministic Duplicate Detection Fingerprint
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
      currency: extractCurrency(cleanMsg),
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
      destinationBank: isCredit ? bankName : destBank,
      receiverAccountMasked: !isCredit ? destAccount : null,
      senderAccountMasked: isCredit ? destAccount : null,
      sourceBank: isCredit ? srcBank : bankName,
    );
  }
}
