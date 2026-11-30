import 'package:intl/intl.dart';

import '../models/parsed_bank_transaction.dart';
import 'bank_sms_parser.dart';

/// Base class providing robust normalization, security rejection,
/// date/number extraction, and fingerprint calculation for all bank parsers.
abstract class BaseBankSmsParser implements BankSmsParser {
  @override
  bool canParse(String senderId, String message) {
    final normalizedSender = senderId.trim().toLowerCase();
    for (final supported in supportedSenderIds) {
      if (normalizedSender == supported.toLowerCase() ||
          normalizedSender.contains(supported.toLowerCase())) {
        return true;
      }
    }
    return false;
  }

  /// Normalizes SMS text by stripping zero-width characters, normalizing whitespace
  String normalize(String text) {
    return text
        .replaceAll(RegExp(r'[\u200B-\u200D\uFEFF]'), '') // remove zero-width chars
        .replaceAll(RegExp(r'\r\n|\r|\n'), ' ') // replace line breaks with space
        .replaceAll(RegExp(r'\s+'), ' ') // collapse multi-spaces
        .trim();
  }

  /// Checks if message contains security credentials, OTPs, or password resets.
  /// Rule: NEVER collect OTPs, passwords, or unrelated personal messages.
  bool isSecurityOrOtp(String text) {
    final lower = text.toLowerCase();
    final otpPatterns = [
      r'\botp\b',
      r'one-time\s+password',
      r'one-time\s+verification',
      r'verification\s+code',
      r'security\s+code',
      r'confirmation\s+code',
      r'secret\s+code',
      r'do\s+not\s+share\s+this\s+code',
      r'never\s+share\s+this\s+code',
      r'do\s+not\s+disclose',
      r'pin\s+code',
      r'password\s+reset',
      r'temporary\s+password',
      r'ሚስጥር\s*ቁጥር',
      r'የማረጋገጫ\s*ኮድ',
      r'ለማንም\s*አያጋሩ',
      r'eegumsa',
    ];

    for (final pattern in otpPatterns) {
      if (RegExp(pattern, caseSensitive: false).hasMatch(lower)) {
        return true;
      }
    }
    return false;
  }

  /// Checks if message is purely an advertisement, marketing offer, or loan pitch
  bool isPromotionalOrSpam(String text) {
    final lower = text.toLowerCase();
    final promoPatterns = [
      r'congratulations!.*you\s+qualify\s+for',
      r'enjoy\s+special\s+discount',
      r'happy\s+holiday',
      r'apply\s+now\s+for\s+loan',
      r'download\s+our\s+new\s+app',
      r'promo\b',
    ];

    for (final pattern in promoPatterns) {
      if (RegExp(pattern, caseSensitive: false).hasMatch(lower)) {
        return true;
      }
    }
    return false;
  }

  /// Currency pattern matching ETB, Birr, USD, EUR, GBP, Amharic ብር, and Oromo Qarshii
  static const String currencyPattern = r'(?:ETB|Birr|ብር|Qarshii|USD|\$|EUR|€|GBP|£)';

  /// Checks if message indicates currency conversion or foreign exchange between accounts
  bool isCurrencyConversion(String text) {
    final lower = text.toLowerCase();
    return lower.contains('currency conversion') ||
        lower.contains('currency exchange') ||
        lower.contains('forex') ||
        lower.contains('fx conversion') ||
        lower.contains('conversion to') ||
        lower.contains('converted to') ||
        lower.contains('exchange rate') ||
        lower.contains(' fx ');
  }

  /// Detects if the message describes a transfer TO the user's own account (i.e. INCOME, not expense).
  /// Patterns like "NAME has transferred ETB X to your account" or "transferred to your account"
  /// are credits, not debits, even though they contain the word "transferred".
  /// This method MUST be called before direction detection in ALL parsers.
  bool isTransferToSelf(String text) {
    final lower = text.toLowerCase();
    // "KENENISA JALETO has transferred ETB 8,219.56 to your account '2908*******811'"
    if (RegExp(r'has\s+transferred\s+.*?to\s+your\s+account', caseSensitive: false).hasMatch(lower)) {
      return true;
    }
    // "transferred ETB X to your account" (without "has")
    if (RegExp(r'transferred\s+(?:etb|usd|eur|gbp|birr)?\s*[0-9,]+(?:\.[0-9]+)?\s+to\s+your\s+account', caseSensitive: false).hasMatch(lower)) {
      return true;
    }
    // "credited to your account"
    if (RegExp(r'credited\s+to\s+your\s+account', caseSensitive: false).hasMatch(lower)) {
      return true;
    }
    // "deposited to your account" / "deposited into your account"
    if (RegExp(r'deposited\s+(?:to|into)\s+your\s+account', caseSensitive: false).hasMatch(lower)) {
      return true;
    }
    return false;
  }

  /// Extracts transaction currency (defaults to ETB)
  String extractCurrency(String text) {
    final upper = text.toUpperCase();
    if (upper.contains('USD') || text.contains(r'$')) return 'USD';
    if (upper.contains('EUR') || text.contains('€')) return 'EUR';
    if (upper.contains('GBP') || text.contains('£')) return 'GBP';
    return 'ETB';
  }

  /// Parses monetary amounts, safely handling comma thousand separators and decimals.
  /// Example: 'ETB 1,250.50', '2,500.00 Birr', 'USD 50.00', 'ETB100.00'
  double? parseAmount(String text, RegExp amountPattern) {
    final match = amountPattern.firstMatch(text);
    if (match == null) return null;

    final rawVal = match.group(1);
    if (rawVal == null) return null;

    final cleaned = rawVal.replaceAll(',', '').trim();
    return double.tryParse(cleaned);
  }

  /// Extracts available or current account balance if present in the message
  double? extractBalance(String text) {
    final balancePatterns = [
      RegExp(r'(?:current|avail(?:able)?|new)?\s*bal(?:ance)?(?:\s*is)?(?:\s*[:=-])?\s*(?:' + currencyPattern + r')?\s*([0-9,]+(?:\.[0-9]{1,2})?)', caseSensitive: false),
      RegExp(r'(?:' + currencyPattern + r')\s*([0-9,]+(?:\.[0-9]{1,2})?)\s*(?:is\s+your\s+current\s+balance|bal(?:ance)?)', caseSensitive: false),
      RegExp(r'\bbal(?:ance)?\s*[:=-]?\s*(?:' + currencyPattern + r')?\s*([0-9,]+(?:\.[0-9]{1,2})?)', caseSensitive: false),
      // Amharic: ቀሪ ሒሳብ / የአሁን ሒሳብዎ
      RegExp(r'(?:ቀሪ|የአሁን)?\s*ሒሳብ(?:ዎ)?(?:\s*ነው)?(?:\s*[:=-])?\s*(?:' + currencyPattern + r')?\s*([0-9,]+(?:\.[0-9]{1,2})?)', caseSensitive: false),
      RegExp(r'(?:' + currencyPattern + r')\s*([0-9,]+(?:\.[0-9]{1,2})?)\s*(?:ቀሪ\s+ሒሳብ|ሒሳብዎ)', caseSensitive: false),
      // Afaan Oromoo: hafe / hambaa
      RegExp(r'(?:hafe|hambaa|haftee)\s*[:=-]?\s*(?:' + currencyPattern + r')?\s*([0-9,]+(?:\.[0-9]{1,2})?)', caseSensitive: false),
    ];

    for (final pattern in balancePatterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final raw = match.group(1)?.replaceAll(',', '').trim();
        final parsed = double.tryParse(raw ?? '');
        if (parsed != null && parsed >= 0) return parsed;
      }
    }
    return null;
  }

  /// Extracts service charge or transaction fee if explicitly stated
  double? extractFee(String text) {
    final feePatterns = [
      RegExp(r'(?:service\s+charge|fee|trans(?:action)?\s+fee)(?:\s*is)?(?:\s*[:=-])?\s*(?:' + currencyPattern + r')?\s*([0-9,]+(?:\.[0-9]{1,2})?)', caseSensitive: false),
    ];

    for (final pattern in feePatterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final raw = match.group(1)?.replaceAll(',', '').trim();
        final parsed = double.tryParse(raw ?? '');
        if (parsed != null && parsed >= 0) return parsed;
      }
    }
    return null;
  }

  /// Extracts the primary transaction amount.
  /// Automatically distinguishes the transaction amount from balance or fee amounts.
  double? extractTransactionAmount(
    String text, {
    double? knownBalance,
    double? knownFee,
  }) {
    // 1. Direct action-associated amount patterns (Highest Confidence)
    final directActionPatterns = [
      RegExp(
        r'(?:credited|debited|transferred|transfer\s+of|paid|payment\s+of|withdrawn|withdrawal\s+of|received|deposit(?:ed)?|recharge\s+of|recharged|deducted|bought)\s*(?:with|by|for|of|is)?\s*[:=-]?\s*(?:' + currencyPattern + r')?\s*([0-9,]+(?:\.[0-9]{1,2})?)',
        caseSensitive: false,
      ),
      RegExp(
        r'(?:' + currencyPattern + r')\s*([0-9,]+(?:\.[0-9]{1,2})?)\s*(?:has\s+been|was|is)?\s*(?:debited|credited|transferred|withdrawn|deposited|paid|received|deducted)',
        caseSensitive: false,
      ),
      RegExp(
        r'\b([0-9,]+(?:\.[0-9]{1,2})?)\s*(?:' + currencyPattern + r')\b\s*(?:has\s+been|was|is)?\s*(?:debited|credited|transferred|withdrawn|deposited|paid|received|deducted)',
        caseSensitive: false,
      ),
      // Amharic action patterns:
      RegExp(
        r'(?:ገቢ|ተቀብለዋል|ተላልፏል|ተከፍሏል|ወጪ|ተቀንሷል|ተቀማጭ)\s*[:=-]?\s*(?:' + currencyPattern + r')?\s*([0-9,]+(?:\.[0-9]{1,2})?)',
        caseSensitive: false,
      ),
      RegExp(
        r'([0-9,]+(?:\.[0-9]{1,2})?)\s*(?:' + currencyPattern + r')\s*(?:ገቢ|ተቀብለዋል|ተላልፏል|ተከፍሏል|ወጪ)',
        caseSensitive: false,
      ),
      // Afaan Oromoo action patterns:
      RegExp(
        r'(?:galii|ergameera|kaffalameera|baasii|fudhattaniittu)\s*[:=-]?\s*(?:' + currencyPattern + r')?\s*([0-9,]+(?:\.[0-9]{1,2})?)',
        caseSensitive: false,
      ),
    ];

    for (final pattern in directActionPatterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final raw = match.group(1)?.replaceAll(',', '').trim();
        final val = double.tryParse(raw ?? '');
        if (val != null && val > 0) {
          // Direct action patterns are high confidence — the amount is directly
          // tied to a transaction keyword. Only skip if balance check passes AND
          // there's another amount candidate in the text that isn't the balance.
          if (knownBalance != null && (val - knownBalance).abs() < 0.001) {
            // Check if there are other distinct amounts in the text
            final allAmounts = RegExp(r'(?:' + currencyPattern + r')\s*([0-9,]+(?:\.[0-9]{1,2})?)', caseSensitive: false)
                .allMatches(text)
                .map((m) => double.tryParse(m.group(1)?.replaceAll(',', '') ?? ''))
                .where((v) => v != null && v > 0)
                .toSet();
            if (allAmounts.length <= 1) {
              // Only one amount in the entire text — it must be both the transaction amount
              // AND the balance (e.g. withdrew all remaining funds). Return it.
              return val;
            }
            continue;
          }
          return val;
        }
      }
    }

    // 2. Fallback: Find any currency amount that is not the known balance or known fee
    final generalPatterns = [
      RegExp(r'(?:' + currencyPattern + r')\s*([0-9,]+(?:\.[0-9]{1,2})?)', caseSensitive: false),
      RegExp(r'([0-9,]+(?:\.[0-9]{1,2})?)\s*(?:' + currencyPattern + r')', caseSensitive: false),
    ];

    for (final pattern in generalPatterns) {
      final matches = pattern.allMatches(text);
      for (final match in matches) {
        final raw = match.group(1)?.replaceAll(',', '').trim();
        final val = double.tryParse(raw ?? '');
        if (val != null && val > 0) {
          if (knownBalance != null && (val - knownBalance).abs() < 0.001) continue;
          if (knownFee != null && (val - knownFee).abs() < 0.001) continue;
          return val;
        }
      }
    }

    return null;
  }

  /// Extracts account suffix (e.g. '123' from '1000*******123', 'account '2908******812'', 'Account 1234')
  /// When [isIncome] is provided, prioritizes the user's account:
  /// - Income: destination account ("to your account", "credited to account", "into account")
  /// - Expense: source account ("from your account", "from account", "debited from account")
  String? extractAccountSuffix(String text, {bool? isIncome}) {
    if (isIncome == true) {
      final incomeUserPatterns = [
        RegExp(r'(?:to\s+(?:your\s+)?account|into\s+(?:your\s+)?account|credited\s+to\s+(?:your\s+)?account|your\s+account)(?:\s*(?:no|number|\.))?\s*[:=-]?\s*[\x27\x22]?([0-9*xX]+)[\x27\x22]?', caseSensitive: false),
        RegExp(r'\bto\s+[\x27\x22]?([0-9*xX]{4,})[\x27\x22]?', caseSensitive: false),
      ];
      for (final p in incomeUserPatterns) {
        final match = p.firstMatch(text);
        if (match != null) {
          final res = _cleanAccountSuffix(match.group(1)!);
          if (res != null) return res;
        }
      }
    } else if (isIncome == false) {
      final expenseUserPatterns = [
        RegExp(r'(?:from\s+(?:your\s+)?account|debited\s+from\s+(?:your\s+)?account|your\s+account)(?:\s*(?:no|number|\.))?\s*[:=-]?\s*[\x27\x22]?([0-9*xX]+)[\x27\x22]?', caseSensitive: false),
        RegExp(r'\bfrom\s+[\x27\x22]?([0-9*xX]{4,})[\x27\x22]?', caseSensitive: false),
      ];
      for (final p in expenseUserPatterns) {
        final match = p.firstMatch(text);
        if (match != null) {
          final res = _cleanAccountSuffix(match.group(1)!);
          if (res != null) return res;
        }
      }
    }

    final patterns = [
      RegExp(r"(?:your\s+account|account|acct|a/c)(?:\s*(?:no|number|\.))?\s*[:=-]?\s*['\x22]?([0-9*xX]+)['\x22]?", caseSensitive: false),
      RegExp(r"wallet\s*[:=-]?\s*['\x22]?([0-9*xX]+)['\x22]?", caseSensitive: false),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final res = _cleanAccountSuffix(match.group(1)!);
        if (res != null) return res;
      }
    }
    return null;
  }

  String? _cleanAccountSuffix(String rawAcct) {
    if (rawAcct.contains('*') || rawAcct.toLowerCase().contains('x')) {
      final parts = rawAcct.split(RegExp(r'[*xX]+'));
      final lastPart = parts.lastWhere((p) => p.isNotEmpty, orElse: () => '');
      if (lastPart.isNotEmpty) return lastPart;
    }
    return rawAcct.length > 4 ? rawAcct.substring(rawAcct.length - 4) : rawAcct;
  }

  /// Extracts transaction reference or identifier from message
  String? extractTransactionReference(String text) {
    final patterns = [
      RegExp(
        r'\b(?:transaction\s+(?:number|no|id)|trans\.\s*id|trans\s+id|txn\s*(?:id|no)?|reference(?:\s*(?:no|number|\.))?\s*|ref(?:\s*(?:no|number|\.))?)\s*(?:is)?\s*[:=-]?\s*([A-Za-z0-9]+)',
        caseSensitive: false,
      ),
      RegExp(r'\b(FT[0-9A-Za-z]{6,16})\b'),
      RegExp(r'\b(CO[0-9A-Za-z]{6,16})\b'),
      RegExp(r'\b(CI[0-9A-Za-z]{6,16})\b'),
      RegExp(r'\b(CP[0-9A-Za-z]{6,16})\b'),
      RegExp(r'\b(CW[0-9A-Za-z]{6,16})\b'),
      RegExp(r'\b(DKK[0-9A-Za-z]{6,16})\b'),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final res = match.group(1);
        if (res != null && res.isNotEmpty && res.toLowerCase() != 'is' && res.toLowerCase() != 'no') {
          return res;
        }
      }
    }
    return null;
  }

  /// Parses timestamp from message text using multiple common Ethiopian bank SMS formats
  DateTime? extractDateTime(String text) {
    // 1. DD/MM/YYYY or DD-MM-YYYY with optional HH:mm:ss or HH:mm and optional AM/PM
    final dmyPattern = RegExp(
      r'\b(\d{1,2})[/-](\d{1,2})[/-](\d{4})(?:\s+(\d{1,2}):(\d{2})(?::(\d{2}))?\s*(?:([AaPp][Mm]))?)?\b',
    );
    final dmyMatch = dmyPattern.firstMatch(text);
    if (dmyMatch != null) {
      try {
        final day = int.parse(dmyMatch.group(1)!);
        final month = int.parse(dmyMatch.group(2)!);
        final year = int.parse(dmyMatch.group(3)!);
        var hour = dmyMatch.group(4) != null ? int.parse(dmyMatch.group(4)!) : 0;
        final minute = dmyMatch.group(5) != null ? int.parse(dmyMatch.group(5)!) : 0;
        final second = dmyMatch.group(6) != null ? int.parse(dmyMatch.group(6)!) : 0;
        final ampm = dmyMatch.group(7);
        if (ampm != null) {
          if (ampm.toUpperCase() == 'PM' && hour < 12) hour += 12;
          if (ampm.toUpperCase() == 'AM' && hour == 12) hour = 0;
        }
        return DateTime(year, month, day, hour, minute, second);
      } catch (_) {}
    }

    // 2. YYYY-MM-DD or YYYY/MM/DD with optional HH:mm:ss or HH:mm
    final ymdPattern = RegExp(
      r'\b(\d{4})[/-](\d{1,2})[/-](\d{1,2})(?:\s+(\d{1,2}):(\d{2})(?::(\d{2}))?)?\b',
    );
    final ymdMatch = ymdPattern.firstMatch(text);
    if (ymdMatch != null) {
      try {
        final year = int.parse(ymdMatch.group(1)!);
        final month = int.parse(ymdMatch.group(2)!);
        final day = int.parse(ymdMatch.group(3)!);
        final hour = ymdMatch.group(4) != null ? int.parse(ymdMatch.group(4)!) : 0;
        final minute = ymdMatch.group(5) != null ? int.parse(ymdMatch.group(5)!) : 0;
        final second = ymdMatch.group(6) != null ? int.parse(ymdMatch.group(6)!) : 0;
        return DateTime(year, month, day, hour, minute, second);
      } catch (_) {}
    }

    return null;
  }

  /// Calculates a strong deterministic fingerprint to prevent duplicate transactions.
  /// Rule: Do not use amount and date alone as a duplicate key.
  String generateFingerprint({
    required String bankCode,
    String? accountSuffix,
    String? reference,
    required BankTransactionDirection direction,
    required double amount,
    required DateTime date,
    String? counterparty,
  }) {
    if (reference != null && reference.trim().isNotEmpty) {
      return '$bankCode:${accountSuffix ?? "NA"}:${reference.trim()}';
    }

    // Fallback fingerprint incorporates bank, account, direction, exact 2-decimal amount,
    // minute-precision date, and normalized counterparty.
    final dateStr = DateFormat('yyyy-MM-dd-HH:mm').format(date);
    final cpNorm = (counterparty ?? 'NA')
        .replaceAll(RegExp(r'\s+'), '')
        .toUpperCase();
    return '$bankCode:${accountSuffix ?? "NA"}:${direction.name}:${amount.toStringAsFixed(2)}:$dateStr:$cpNorm';
  }

  /// Extracts destination bank for an outgoing transfer or defaults to current bank for intra-bank transfers
  String? extractDestinationBank(String text, {required String currentBankName, required bool isOutgoing}) {
    final lower = text.toLowerCase();

    if (!isOutgoing) {
      return currentBankName;
    }

    if (RegExp(r'\b(?:to|at|into|via)\s+(?:commercial\s+bank\s+of\s+ethiopia|cbe|cbebirr)\b').hasMatch(lower) ||
        lower.contains('cbe account') ||
        lower.contains('cbebirr')) {
      return 'Commercial Bank of Ethiopia';
    }
    if (RegExp(r'\b(?:to|at|into|via)\s+(?:dashen\s+bank|dashn\s+bank|dashen|dashn|amole)\b').hasMatch(lower) ||
        lower.contains('dashen account') ||
        lower.contains('dashn account') ||
        lower.contains('amole')) {
      return 'Dashen Bank';
    }
    if (RegExp(r'\b(?:to|at|into|via)\s+(?:telebirr|ethio\s+telecom)\b').hasMatch(lower) ||
        lower.contains('telebirr')) {
      return 'Telebirr';
    }
    if (RegExp(r'\b(?:to|at|into|via)\s+(?:bank\s+of\s+abyssinia|boa|abyssinia)\b').hasMatch(lower) ||
        lower.contains('boa account') ||
        lower.contains('abyssinia account')) {
      return 'Bank of Abyssinia';
    }
    if (RegExp(r'\b(?:to|at|into|via)\s+(?:awash\s+bank|awash)\b').hasMatch(lower) ||
        lower.contains('awash account')) {
      return 'Awash Bank';
    }
    if (RegExp(r'\b(?:to|at|into|via)\s+(?:cooperative\s+bank\s+of\s+oromia|oromia\s+bank|coopbank|coop)\b').hasMatch(lower) ||
        lower.contains('coop account') ||
        lower.contains('oromia account')) {
      return 'Cooperative Bank of Oromia';
    }
    if (lower.contains('wegagen')) return 'Wegagen Bank';
    if (lower.contains('hibret') || lower.contains('united bank')) return 'Hibret Bank';
    if (lower.contains('nib bank') || lower.contains('nib international')) return 'Nib International Bank';
    if (lower.contains('zemen')) return 'Zemen Bank';
    if (lower.contains('berhan')) return 'Berhan Bank';
    if (lower.contains('siinqee')) return 'Siinqee Bank';
    if (lower.contains('enat')) return 'Enat Bank';
    if (lower.contains('bunna')) return 'Bunna Bank';
    if (lower.contains('tseday')) return 'Tseday Bank';

    // If an outgoing transfer mentions no external bank, it is an intra-bank transfer
    if (lower.contains('transferred') ||
        lower.contains('transfer to') ||
        lower.contains('transfer') ||
        lower.contains('sent')) {
      return currentBankName;
    }

    return null;
  }

  /// Extracts source bank for an incoming transfer or defaults to current bank for intra-bank deposits
  String? extractSourceBank(String text, {required String currentBankName, required bool isIncoming}) {
    if (!isIncoming) {
      return currentBankName;
    }

    final lower = text.toLowerCase();
    if (RegExp(r'\b(?:from|via)\s+(?:commercial\s+bank\s+of\s+ethiopia|cbe|cbebirr)\b').hasMatch(lower)) {
      return 'Commercial Bank of Ethiopia';
    }
    if (RegExp(r'\b(?:from|via)\s+(?:dashen\s+bank|dashn\s+bank|dashen|dashn|amole)\b').hasMatch(lower)) {
      return 'Dashen Bank';
    }
    if (RegExp(r'\b(?:from|via)\s+(?:telebirr|ethio\s+telecom)\b').hasMatch(lower)) {
      return 'Telebirr';
    }
    if (RegExp(r'\b(?:from|via)\s+(?:bank\s+of\s+abyssinia|boa|abyssinia)\b').hasMatch(lower)) {
      return 'Bank of Abyssinia';
    }
    if (RegExp(r'\b(?:from|via)\s+(?:awash\s+bank|awash)\b').hasMatch(lower)) {
      return 'Awash Bank';
    }
    if (RegExp(r'\b(?:from|via)\s+(?:cooperative\s+bank\s+of\s+oromia|oromia\s+bank|coopbank|coop)\b').hasMatch(lower)) {
      return 'Cooperative Bank of Oromia';
    }

    return currentBankName;
  }

  /// Extracts counterparty name (sender for income, recipient for expense)
  String? extractCounterpartyName(String text, {required bool isIncome}) {
    if (isIncome) {
      final patterns = [
        // "Dear Customer, KENENISA JALETO has transferred..." or "KENENISA JALETO has transferred..."
        RegExp(r"(?:Dear\s+Customer,?\s*)?([A-Z][A-Za-z\s.'']{2,40}?)\s+has\s+transferred\s+", caseSensitive: false),
        // Telebirr / CBE style: "from 251911223344 (ABEBE KEBEDE)" or "from account 1********2782 (Murtessa Shoga Hussein)"
        RegExp(r"\bfrom\s+(?:account\s+|acct\s+|no\.?\s*)?(?:[0-9+*xX\s-]+\s*)?\(([^)]+)\)", caseSensitive: false),
        RegExp(r"\bfrom\s+account\s+(?:[0-9+*xX\s-]+\s+)?([A-Za-z\s.'']{2,40}?)(?=\s+(?:to|at|on|via|ref|bal|\.|$))", caseSensitive: false),
        RegExp(r"\bfrom\s+([A-Za-z\s.'']+?)\s*\([0-9+*xX\s-]+\)", caseSensitive: false),
        // "credited with ETB X from/by ABEBE KEBEDE" or "received from ABEBE KEBEDE"
        RegExp(r"\b(?:credited\s+(?:with|by)?.*?by|credited\s+by|deposited\s+by|received\s+from|transferred\s+from|by|from)\s+([A-Za-z\s.'']+?)(?=\s+(?:to|at|on|via|ref|bal|balance|current|service|thank|\.\$|\bETB\b|\bUSD\b|\bCI\b|\bCP\b|\bFT\b)|$)", caseSensitive: false),
        RegExp(r"\bfrom\s+([A-Za-z\s.'']+?)\s*(?:\(|$)", caseSensitive: false),
        // Amharic: ከ [NAME] ተቀብለዋል or ከ account ... (NAME)
        RegExp(r"ከ\s+(?:ሒሳብ\s+|account\s+)?(?:[0-9*xX\s-]+\s*)?\(([^)]+)\)", caseSensitive: false),
        RegExp(r"ከ\s+([^\s]+(?:\s+[^\s]+){1,3}?)\s*(?:\([^\)]+\))?\s*(?:ብር|\d|ተቀብለዋል)", caseSensitive: false),
      ];
      for (final p in patterns) {
        final match = p.firstMatch(text);
        if (match != null) {
          final candidate = cleanCounterpartyCandidate(match.group(1));
          if (candidate != null) return candidate;
        }
      }
    } else {
      final patterns = [
        // Telebirr / CBE with name in parens: "to 251922334455 (HAILU TESFAYE)" or "to account 1********0821 (Elias Assefa Feleke)"
        RegExp(r"\bto\s+(?:account\s+|acct\s+|no\.?\s*)?(?:[0-9+*xX\s-]+\s*)?\(([^)]+)\)", caseSensitive: false),
        RegExp(r"\bto\s+account\s+(?:[0-9+*xX\s-]+\s+)?([A-Za-z\s.'']{2,40}?)(?=\s+(?:at|on|via|ref|bal|\.|$))", caseSensitive: false),
        RegExp(r"\bto\s+([A-Za-z\s.'']+?)\s*\([0-9+*xX\s-]+\)", caseSensitive: false),
        // "transferred to CHALA LEMMA" or "paid to SUPERMARKET"
        RegExp(r"\b(?:for\s+transfer\s+to|transferred\s+to|transfer\s+to|paid\s+to|sent\s+to|to)\s+([A-Za-z\s.'']+?)(?=\s+(?:at|on|via|\(acc|acc(?:ount)?|ref|bal|balance|current|service|thank|\.\$|\bETB\b|\bUSD\b|\bCI\b|\bCP\b|\bFT\b)|$)", caseSensitive: false),
        RegExp(r"\b(?:paid\s+to|to)\s+([A-Za-z\s.'']+?)(?=\s+on|\s+ref|\s+current|\.|$)", caseSensitive: false),
        // Amharic: ወደ [NAME] ተላልፏል / ተከፍሏል or ወደ account ... (NAME)
        RegExp(r"ወደ\s+(?:ሒሳብ\s+|account\s+)?(?:[0-9*xX\s-]+\s*)?\(([^)]+)\)", caseSensitive: false),
        RegExp(r"ወደ\s+([^\s]+(?:\s+[^\s]+){1,3}?)\s*(?:\([^\)]+\))?\s*(?:ብር|\d|ተላልፏል|ተከፍሏል)", caseSensitive: false),
      ];
      for (final p in patterns) {
        final match = p.firstMatch(text);
        if (match != null) {
          final candidate = cleanCounterpartyCandidate(match.group(1));
          if (candidate != null) return candidate;
        }
      }
    }
    return null;
  }

  /// Extracts a person or merchant display name from a counterparty string (e.g. extracts 'JOHN DOE' from '251911234567 (JOHN DOE)')
  String? extractPersonName(String? raw) {
    if (raw == null) return null;
    final parenMatch = RegExp(r'\(([^)]+)\)').firstMatch(raw);
    if (parenMatch != null) {
      final inside = parenMatch.group(1)?.trim();
      if (inside != null && RegExp(r'[A-Za-z\u1200-\u137F]').hasMatch(inside)) {
        return inside;
      }
    }
    return raw;
  }

  /// Cleans raw extracted counterparty strings from trailing prepositions and noise words
  String? cleanCounterpartyCandidate(String? raw) {
    if (raw == null) return null;
    var cleaned = raw.trim();

    cleaned = cleaned.replaceAll(RegExp(r'[\s.,;:!?-]+$'), '').trim();
    cleaned = cleaned.replaceAll(RegExp(r'\s+(?:on|at|via|ref|bal|is|with|from|to)$', caseSensitive: false), '').trim();
    cleaned = cleaned.replaceAll(RegExp(r'[\s.,;:!?-]+$'), '').trim();
    if (cleaned.length < 2) return null;

    final lower = cleaned.toLowerCase();
    // Expanded invalid words: "your", "my", "the", "dear", "customer", "dear customer"
    final invalidWords = {
      'atm', 'branch', 'account', 'your account', 'your', 'my', 'the',
      'self', 'cash', 'bank', 'service', 'etb', 'usd', 'telebirr', 'cbe',
      'dashen', 'dashn', 'dear', 'customer', 'dear customer',
    };
    if (invalidWords.contains(lower)) return null;

    // If candidate is purely numeric or phone/account symbols:
    if (RegExp(r'^[0-9\s*xX\-_+]+$').hasMatch(cleaned)) {
      final digitsOnly = cleaned.replaceAll(RegExp(r'[^0-9]'), '');
      // Ethiopian mobile numbers: 9 to 13 digits (e.g. 0911..., 0711..., 2519..., +2519...)
      if (digitsOnly.length >= 9 && digitsOnly.length <= 13) {
        return cleaned;
      }
      return null;
    }

    return cleaned;
  }

  /// Extracts counterparty account number or masked identifier
  String? extractCounterpartyAccount(String text, {bool? isIncome}) {
    if (isIncome == true) {
      // For income, counterparty account is source (from account ...)
      final p = RegExp(r'(?:from\s+account|from\s+acct|from)\s+(?:no\.?\s*)?[\x27\x22]?([0-9*xX]{4,16})[\x27\x22]?', caseSensitive: false);
      final m = p.firstMatch(text);
      if (m != null) return m.group(1)?.trim();
    } else if (isIncome == false) {
      // For expense, counterparty account is destination (to account ...)
      final p = RegExp(r'(?:to\s+account|to\s+acct|to)\s+(?:no\.?\s*)?[\x27\x22]?([0-9*xX]{4,16})[\x27\x22]?', caseSensitive: false);
      final m = p.firstMatch(text);
      if (m != null) return m.group(1)?.trim();
    }

    final patterns = [
      RegExp(r'\((?:acc(?:ount)?[:\s]*)?([0-9*xX]{4,16})\)', caseSensitive: false),
      RegExp(r'(?:to|from)\s+account\s+(?:number\s+)?([0-9*xX]{4,16})', caseSensitive: false),
      RegExp(r'\bdest\s*account\s*[:=-]?\s*([0-9*xX]{4,16})', caseSensitive: false),
    ];
    for (final p in patterns) {
      final match = p.firstMatch(text);
      if (match != null) {
        return match.group(1)?.trim();
      }
    }
    return null;
  }
}
