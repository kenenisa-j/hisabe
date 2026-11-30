import '../base_bank_sms_parser.dart';
import '../../models/bank_profile.dart';
import '../../models/parsed_bank_transaction.dart';

/// Bank of Oromia / Cooperative Bank of Oromia (Coopbank) SMS Parser
///
/// Handles SMS alerts from Oromia Bank and Cooperative Bank of Oromia (Sender IDs: OromiaBank, COOP, CoopBank).
class OromiaParser extends BaseBankSmsParser {
  @override
  String get bankCode => 'OROMIA';

  @override
  String get bankName => 'Bank of Oromia';

  @override
  List<String> get supportedSenderIds => const [
        'OromiaBank',
        'COOP',
        'CoopBank',
        'Cooperative Bank of Oromia',
      ];

  @override
  BankProfile get profile => const BankProfile(
        code: 'OROMIA',
        name: 'Bank of Oromia',
        shortName: 'Oromia Bank',
        supportedSenderIds: [
          'OromiaBank',
          'COOP',
          'CoopBank',
          'Cooperative Bank of Oromia'
        ],
        defaultCurrency: 'ETB',
        verificationLevel: BankVerificationLevel.verified,
        isSupported: true,
        isEnabled: true,
        website: 'https://coopbankoromia.com.et',
        note: 'Official Cooperative Bank of Oromia & Oromia Bank SMS format verified with live transaction notifications.',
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
        reason: 'Oromia Bank promotional notification.',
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

    if (!hasCreditKeyword && !hasDebitKeyword) {
      return ParsedBankTransaction.unsupported(
        bankCode: bankCode,
        bankName: bankName,
        reason: 'Message does not contain recognized Oromia Bank credit/debit indicators.',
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
        reason: 'Unable to extract valid positive transaction amount from Oromia Bank notification.',
        rawMessage: cleanMsg,
        timestamp: smsTimestamp,
      );
    }

    // 6. Account Suffix
    final accountSuffix = extractAccountSuffix(cleanMsg, isIncome: isCredit);

    // 7. Reference Number
    final reference = extractTransactionReference(cleanMsg);

    // 8. Counterparty & Bank Extraction
    String? counterparty = extractCounterpartyName(cleanMsg, isIncome: isCredit);
    final counterpartyAccount = extractCounterpartyAccount(cleanMsg, isIncome: isCredit);
    final destBank = extractDestinationBank(cleanMsg, currentBankName: bankName, isOutgoing: !isCredit);
    final srcBank = extractSourceBank(cleanMsg, currentBankName: bankName, isIncoming: isCredit);

    // 9. Date and Time
    final txDate = extractDateTime(cleanMsg) ?? smsTimestamp ?? DateTime.now();

    // 10. Direction and Transaction Type
    final direction = isCredit ? BankTransactionDirection.income : BankTransactionDirection.expense;
    BankTransactionType txType;
    if (isCredit) {
      txType = counterparty != null ? BankTransactionType.transferIn : BankTransactionType.deposit;
    } else {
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
