import '../base_bank_sms_parser.dart';
import '../../models/bank_profile.dart';
import '../../models/parsed_bank_transaction.dart';

/// Bank of Abyssinia (BOA) SMS Parser
///
/// Parses authentic transaction notifications from Bank of Abyssinia (Sender IDs: BOA, Abyssinia).
class BoaParser extends BaseBankSmsParser {
  @override
  String get bankCode => 'BOA';

  @override
  String get bankName => 'Bank of Abyssinia';

  @override
  List<String> get supportedSenderIds => const [
        'BOA',
        'Abyssinia',
        'BankOfAbyssinia',
      ];

  @override
  BankProfile get profile => const BankProfile(
        code: 'BOA',
        name: 'Bank of Abyssinia',
        shortName: 'Abyssinia',
        supportedSenderIds: ['BOA', 'Abyssinia', 'BankOfAbyssinia'],
        defaultCurrency: 'ETB',
        verificationLevel: BankVerificationLevel.verified,
        isSupported: true,
        isEnabled: true,
        website: 'https://www.bankofabyssinia.com',
        note: 'Official Bank of Abyssinia SMS format verified with live transaction notifications.',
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

    // 2. Promotional / Marketing Check
    if (isPromotionalOrSpam(cleanMsg)) {
      return ParsedBankTransaction.ignoredSpam(
        bankCode: bankCode,
        bankName: bankName,
        reason: 'Bank of Abyssinia promotional message.',
        rawMessage: cleanMsg,
        timestamp: smsTimestamp,
      );
    }

    // 3. Balance & Fee (extract first to assist amount disambiguation)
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

    final isReversal = lower.contains('reversal');
    final isRefund = lower.contains('refund');

    if (!hasCreditKeyword && !hasDebitKeyword && !isReversal && !isRefund) {
      return ParsedBankTransaction.unsupported(
        bankCode: bankCode,
        bankName: bankName,
        reason: 'Message does not contain recognized BOA credit/debit transaction statement.',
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
        reason: 'Unable to extract valid positive transaction amount from BOA notification.',
        rawMessage: cleanMsg,
        timestamp: smsTimestamp,
      );
    }

    // 6. Account Suffix
    final accountSuffix = extractAccountSuffix(cleanMsg, isIncome: isCredit);

    // 7. Reference Number
    final reference = extractTransactionReference(cleanMsg);

    // 8. Counterparty / Reason & Destination Bank
    String? counterparty = extractCounterpartyName(cleanMsg, isIncome: isCredit);
    final reasonMatch = RegExp(
      r'(?:Reason|Transfer\s+(?:to|from)|by|from)\s*[:=-]?\s*([^.]+?)(?=\.\s*Ref|\.\s*Current|\.\s*Bal|$)',
      caseSensitive: false,
    ).firstMatch(cleanMsg);
    if (counterparty == null && reasonMatch != null) {
      counterparty = cleanCounterpartyCandidate(reasonMatch.group(1));
    }
    final counterpartyAccount = extractCounterpartyAccount(cleanMsg, isIncome: isCredit);
    final destBank = extractDestinationBank(cleanMsg, currentBankName: bankName, isOutgoing: !isCredit);
    final srcBank = extractSourceBank(cleanMsg, currentBankName: bankName, isIncoming: isCredit);

    // 9. Date and Time
    final txDate = extractDateTime(cleanMsg) ?? smsTimestamp ?? DateTime.now();

    // 10. Direction and Transaction Type (including Reversal detection)
    BankTransactionDirection direction;
    BankTransactionType txType;

    if (isReversal) {
      direction = BankTransactionDirection.reversal;
      txType = BankTransactionType.reversal;
    } else if (isRefund) {
      direction = BankTransactionDirection.refund;
      txType = BankTransactionType.refund;
    } else if (isCredit) {
      direction = BankTransactionDirection.income;
      txType = counterparty != null ? BankTransactionType.transferIn : BankTransactionType.deposit;
    } else {
      direction = BankTransactionDirection.expense;
      if (lower.contains('atm') || lower.contains('withdrawn') || lower.contains('withdrawal')) {
        txType = BankTransactionType.withdrawal;
      } else {
        txType = counterparty != null ? BankTransactionType.transferOut : BankTransactionType.payment;
      }
    }

    // 11. Currency Conversion & Counterparty Roles
    final isConversion = isCurrencyConversion(cleanMsg);
    String? senderName;
    String? receiverName;

    if (isConversion) {
      if (direction == BankTransactionDirection.income) {
        senderName = 'Currency Conversion (Forex)';
        receiverName = 'Your Account';
      } else {
        senderName = 'Your Account';
        receiverName = 'Currency Conversion to ETB';
      }
    } else if (direction == BankTransactionDirection.income) {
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

    // 12. Deterministic Fingerprint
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
      senderAccountMasked: direction == BankTransactionDirection.income ? counterpartyAccount : null,
      receiverAccountMasked: direction == BankTransactionDirection.expense ? counterpartyAccount : null,
      destinationBank: direction == BankTransactionDirection.income ? bankName : destBank,
      sourceBank: direction == BankTransactionDirection.income ? srcBank : bankName,
    );
  }
}
