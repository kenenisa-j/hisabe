import '../base_bank_sms_parser.dart';
import '../../models/bank_profile.dart';
import '../../models/parsed_bank_transaction.dart';

/// Ethio Telecom Telebirr Mobile Money SMS Parser
///
/// Parses authentic transaction messages from Telebirr (Sender IDs: 127, telebirr).
class TelebirrParser extends BaseBankSmsParser {
  @override
  String get bankCode => 'TELEBIRR';

  @override
  String get bankName => 'Telebirr';

  @override
  List<String> get supportedSenderIds => const ['127', 'telebirr'];

  @override
  BankProfile get profile => const BankProfile(
    code: 'TELEBIRR',
    name: 'Telebirr (Ethio Telecom)',
    shortName: 'Telebirr',
    supportedSenderIds: ['127', 'telebirr'],
    defaultCurrency: 'ETB',
    verificationLevel: BankVerificationLevel.verified,
    isSupported: true,
    isEnabled: true,
    website: 'https://www.ethiotelecom.et/telebirr',
    note:
        'Official Ethio Telecom Telebirr mobile money SMS notification format.',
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
        reason: 'Telebirr promotional notification.',
        rawMessage: cleanMsg,
        timestamp: smsTimestamp,
      );
    }

    // 3. Balance & Fee (extract first to assist amount disambiguation)
    final balance = extractBalance(cleanMsg);
    final fee = extractFee(cleanMsg);

    // 4. Direction and Action
    final lower = cleanMsg.toLowerCase();
    final isReceived =
        lower.contains('received') ||
        lower.contains('credited') ||
        lower.contains('deposit') ||
        lower.contains('ተቀብለዋል');
    final isTransferred =
        lower.contains('transferred') ||
        lower.contains('transfered') ||
        lower.contains('transfer to') ||
        lower.contains('transferred to') ||
        lower.contains('sent') ||
        lower.contains('send to') ||
        lower.contains('sent to') ||
        lower.contains('ተላልፏል');
    final isPaid =
        lower.contains('paid') ||
        lower.contains('payment') ||
        lower.contains('bought') ||
        lower.contains('recharged') ||
        lower.contains('purchased') ||
        lower.contains('purchase') ||
        lower.contains('ተከፍሏል');
    final isWithdrawn =
        lower.contains('withdrawn') ||
        lower.contains('withdrawal') ||
        lower.contains('cash out') ||
        lower.contains('debited') ||
        lower.contains('debit') ||
        lower.contains('deducted') ||
        lower.contains('ወጪ');
    final isReversal = lower.contains('reversal') || lower.contains('refund');

    if (!isReceived &&
        !isTransferred &&
        !isPaid &&
        !isWithdrawn &&
        !isReversal) {
      return ParsedBankTransaction.unsupported(
        bankCode: bankCode,
        bankName: bankName,
        reason: 'Message does not match recognized Telebirr financial activity statements.',
        rawMessage: cleanMsg,
        timestamp: smsTimestamp,
      );
    }

    // 5. Amount Extraction
    final amount = extractTransactionAmount(
      cleanMsg,
      knownBalance: balance,
      knownFee: fee,
    );

    if (amount == null || amount <= 0) {
      return ParsedBankTransaction.invalid(
        bankCode: bankCode,
        bankName: bankName,
        reason: 'Unable to extract valid positive transaction amount from Telebirr message.',
        rawMessage: cleanMsg,
        timestamp: smsTimestamp,
      );
    }

    // 6. Account Suffix & Destination Bank Extraction
    String? accountSuffix;
    String? destinationBank;
    String? destAccountMasked;

    // A. Extract user's own Telebirr account number/suffix (e.g. "from your telebirr account 251962629009")
    final userAccountMatch = RegExp(
      r'(?:from\s+)?your\s+(?:telebirr\s+)?account\s*[:=-]?\s*[\x27"]?([0-9*xX]+)[\x27"]?',
      caseSensitive: false,
    ).firstMatch(cleanMsg);
    if (userAccountMatch != null) {
      final raw = userAccountMatch.group(1)!;
      accountSuffix = raw.length > 4 ? raw.substring(raw.length - 4) : raw;
    }

    // B. Check for multi-word bank name transfers (e.g. "to Commercial Bank of Ethiopia account number 1000466550152")
    final multiWordBankTransfer = RegExp(
      r'to\s+(Commercial\s+Bank\s+of\s+Ethiopia|Dashen\s+Bank|Bank\s+of\s+Abyssinia|Awash\s+Bank|Cooperative\s+Bank\s+of\s+Oromia|Wegagen\s+Bank|Hibret\s+Bank|Nib\s+International\s+Bank|Zemen\s+Bank|Berhan\s+Bank|Siinqee\s+Bank|Enat\s+Bank|Bunna\s+Bank|Tseday\s+Bank|Telebirr)\s+account\s+(?:number\s+)?([0-9*xX]+)',
      caseSensitive: false,
    ).firstMatch(cleanMsg);

    if (multiWordBankTransfer != null) {
      destinationBank = multiWordBankTransfer.group(1)!.trim();
      final rawDest = multiWordBankTransfer.group(2)!;
      final destSuffix = rawDest.length > 4
          ? rawDest.substring(rawDest.length - 4)
          : rawDest;
      destAccountMasked = '****$destSuffix';
    } else {
      // Fallback: single-word bank name (e.g. "to CBE account 1000...")
      final bankTransferMatch = RegExp(
        r'to\s+([A-Za-z]+(?:\s+[Bb]ank)?)\s+account\s+(?:number\s+)?([0-9*xX]+)',
        caseSensitive: false,
      ).firstMatch(cleanMsg);

      if (bankTransferMatch != null) {
        final rawBankName = bankTransferMatch.group(1)!.trim();
        // Map short names to full names
        destinationBank = _mapBankShortName(rawBankName);
        final rawDest = bankTransferMatch.group(2)!;
        final destSuffix = rawDest.length > 4
            ? rawDest.substring(rawDest.length - 4)
            : rawDest;
        destAccountMasked = '****$destSuffix';
      }
    }

    // Also try extractDestinationBank from base parser if not yet found
    if (destinationBank == null && !isReceived) {
      destinationBank = extractDestinationBank(
        cleanMsg,
        currentBankName: bankName,
        isOutgoing: true,
      );
    }

    // 7. Reference Number (e.g. "transaction number is CI41XYZ789", "Trans. ID: CO82ABC123", "Transaction ID: CP93DEF456")
    final reference = extractTransactionReference(cleanMsg);

    // 8. Counterparty Extraction
    String? counterparty;

    if (destinationBank != null && destAccountMasked != null) {
      // Interbank transfer: check if there's a recipient contact name in parentheses, e.g. "to CBE account 100012345678 (Abebe Kebede)"
      final nameMatch = RegExp(r'\(([^)]+)\)').firstMatch(cleanMsg);
      if (nameMatch != null) {
        counterparty = cleanCounterpartyCandidate(nameMatch.group(1));
      }
      // Fallback to destination account if no person name
      counterparty ??= 'Account $destAccountMasked';
    } else if (isReceived) {
      // Incoming: "from 251911234567 (JOHN DOE)" or "from 251911234567"
      final fromMatch = RegExp(
        r'from\s+([^.]+?)(?:\.|$)',
        caseSensitive: false,
      ).firstMatch(cleanMsg);
      if (fromMatch != null) {
        final raw = fromMatch.group(1)?.trim();
        if (raw != null &&
            !RegExp(r'your\s+account', caseSensitive: false).hasMatch(raw)) {
          counterparty = cleanCounterpartyCandidate(raw);
        }
      }
    } else {
      // Outgoing: "to 251922334455 (JANE DOE)" or "to 251922334455" or "to Supermarket XYZ"
      final toMatch = RegExp(
        r'to\s+([^.]+?)(?:\.|$)',
        caseSensitive: false,
      ).firstMatch(cleanMsg);
      if (toMatch != null) {
        final raw = toMatch.group(1)?.trim();
        if (raw != null &&
            !RegExp(
              r'(?:telebirr|your)\s+account',
              caseSensitive: false,
            ).hasMatch(raw)) {
          counterparty = cleanCounterpartyCandidate(raw);
        }
      }
    }

    // 9. Date and Time
    final txDate = extractDateTime(cleanMsg) ?? smsTimestamp ?? DateTime.now();

    // 10. Direction and Transaction Type
    BankTransactionDirection direction;
    BankTransactionType txType;

    if (isReversal) {
      direction = isReceived
          ? BankTransactionDirection.refund
          : BankTransactionDirection.reversal;
      txType = isReceived
          ? BankTransactionType.refund
          : BankTransactionType.reversal;
    } else if (isReceived) {
      direction = BankTransactionDirection.income;
      txType = BankTransactionType.transferIn;
    } else if (isTransferred) {
      direction = BankTransactionDirection.expense;
      txType = BankTransactionType.transferOut;
    } else if (isPaid) {
      direction = BankTransactionDirection.expense;
      txType = BankTransactionType.payment;
    } else if (isWithdrawn) {
      direction = BankTransactionDirection.expense;
      txType = BankTransactionType.withdrawal;
    } else {
      direction = BankTransactionDirection.expense;
      txType = BankTransactionType.other;
    }

    // 11. Deterministic Fingerprint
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
      currency: 'ETB',
      direction: direction,
      transactionType: txType,
      transactionDate: txDate,
      availableBalance: balance,
      fee: fee,
      confidenceScore: reference != null ? 0.98 : 0.90,
      parsingStatus: ParsingStatus.parsed,
      rawMessage: cleanMsg,
      fingerprint: fingerprint,
      senderName: isReceived
          ? (extractPersonName(counterparty) ?? counterparty)
          : 'Your Account',
      receiverName: !isReceived
          ? ((extractPersonName(counterparty) ?? counterparty) ??
                (isWithdrawn ? 'Cash / Agent Withdrawal' : null))
          : 'Your Account',
      receiverAccountMasked: destAccountMasked,
      sourceBank: isReceived ? (destinationBank ?? 'Telebirr') : 'Telebirr',
      destinationBank: isReceived
          ? 'Telebirr'
          : (destinationBank ?? 'Telebirr'),
    );
  }

  /// Maps short bank names (from SMS text) to full bank names
  String _mapBankShortName(String shortName) {
    final upper = shortName.toUpperCase().trim();
    if (upper == 'CBE' || upper == 'COMMERCIAL')
      return 'Commercial Bank of Ethiopia';
    if (upper == 'DASHEN' || upper == 'DASHEN BANK') return 'Dashen Bank';
    if (upper == 'BOA' || upper == 'ABYSSINIA') return 'Bank of Abyssinia';
    if (upper == 'AWASH' || upper == 'AWASH BANK') return 'Awash Bank';
    if (upper == 'COOP' || upper == 'COOPBANK' || upper == 'OROMIA')
      return 'Cooperative Bank of Oromia';
    if (upper == 'WEGAGEN') return 'Wegagen Bank';
    if (upper == 'HIBRET') return 'Hibret Bank';
    if (upper == 'NIB') return 'Nib International Bank';
    if (upper == 'ZEMEN') return 'Zemen Bank';
    if (upper == 'BERHAN') return 'Berhan Bank';
    if (upper == 'SIINQEE') return 'Siinqee Bank';
    if (upper == 'ENAT') return 'Enat Bank';
    if (upper == 'BUNNA') return 'Bunna Bank';
    if (upper == 'TSEDAY') return 'Tseday Bank';
    if (upper == 'TELEBIRR') return 'Telebirr';
    // Return as-is if not found
    return shortName;
  }
}
