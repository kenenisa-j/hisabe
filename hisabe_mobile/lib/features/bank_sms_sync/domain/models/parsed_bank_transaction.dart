import 'package:intl/intl.dart';

/// Transaction direction extracted from bank SMS notification
enum BankTransactionDirection {
  income,
  expense,
  refund,
  reversal,
  unknown;

  static BankTransactionDirection fromString(String val) {
    switch (val.toLowerCase().trim()) {
      case 'income':
      case 'credit':
        return BankTransactionDirection.income;
      case 'expense':
      case 'debit':
        return BankTransactionDirection.expense;
      case 'refund':
        return BankTransactionDirection.refund;
      case 'reversal':
        return BankTransactionDirection.reversal;
      default:
        return BankTransactionDirection.unknown;
    }
  }
}

/// Specific financial activity type identified by the parser
enum BankTransactionType {
  transferIn,
  transferOut,
  deposit,
  withdrawal,
  payment,
  fee,
  refund,
  reversal,
  other;

  static BankTransactionType fromString(String val) {
    switch (val.toLowerCase().trim()) {
      case 'transfer_in':
      case 'transferin':
        return BankTransactionType.transferIn;
      case 'transfer_out':
      case 'transferout':
        return BankTransactionType.transferOut;
      case 'deposit':
        return BankTransactionType.deposit;
      case 'withdrawal':
      case 'atm':
        return BankTransactionType.withdrawal;
      case 'payment':
        return BankTransactionType.payment;
      case 'fee':
        return BankTransactionType.fee;
      case 'refund':
        return BankTransactionType.refund;
      case 'reversal':
        return BankTransactionType.reversal;
      default:
        return BankTransactionType.other;
    }
  }
}

/// Status of user registered bank account matching
enum AccountMatchStatus {
  matched,
  unmatched,
  unregistered;

  bool get isMatched => this == AccountMatchStatus.matched;
}

/// Status of the parsing attempt
enum ParsingStatus {
  parsed,
  unsupported,
  ignoredOtp,
  ignoredSpam,
  invalid;

  bool get isSuccess => this == ParsingStatus.parsed;
  bool get shouldIgnore =>
      this == ParsingStatus.ignoredOtp || this == ParsingStatus.ignoredSpam;
}

/// Persistent review status of a detected bank SMS transaction
enum SmsReviewStatus {
  needsReview,
  confirmed,
  rejected,
  possibleDuplicate,
  accountSelectionRequired;

  String get value {
    switch (this) {
      case SmsReviewStatus.confirmed:
        return 'confirmed';
      case SmsReviewStatus.rejected:
        return 'rejected';
      case SmsReviewStatus.possibleDuplicate:
        return 'possible_duplicate';
      case SmsReviewStatus.accountSelectionRequired:
        return 'account_selection_required';
      case SmsReviewStatus.needsReview:
      default:
        return 'needs_review';
    }
  }

  static SmsReviewStatus fromString(String? val) {
    switch (val?.toLowerCase().trim()) {
      case 'confirmed':
        return SmsReviewStatus.confirmed;
      case 'rejected':
        return SmsReviewStatus.rejected;
      case 'possible_duplicate':
      case 'possibleduplicate':
        return SmsReviewStatus.possibleDuplicate;
      case 'account_selection_required':
      case 'accountselectionrequired':
        return SmsReviewStatus.accountSelectionRequired;
      case 'needs_review':
      case 'needsreview':
      default:
        return SmsReviewStatus.needsReview;
    }
  }
}

/// Normalized financial transaction parsed from an authentic bank SMS notification
class ParsedBankTransaction {
  final String bankCode;
  final String bankName;
  final String? accountSuffix;
  final String? transactionReference;
  final String? senderOrCounterparty;
  final double amount;
  final String currency;
  final BankTransactionDirection direction;
  final BankTransactionType transactionType;
  final DateTime transactionDate;
  final double? availableBalance;
  final double? fee;
  final double confidenceScore;
  final ParsingStatus parsingStatus;
  final String? rawMessage;
  final String fingerprint;
  final String? failureReason;
  final bool isDuplicateCandidate;
  final String? duplicateMatchId;
  final SmsReviewStatus reviewStatus;

  // Counterparty and Strict Registered Account Matching fields
  final String? senderName;
  final String? senderAccountMasked;
  final String? sourceBank;
  final String? receiverName;
  final String? receiverAccountMasked;
  final String? destinationBank;
  final String? matchedAccountId;
  final String? matchedAccountName;
  final String? matchedAccountMasked;
  final AccountMatchStatus accountMatchStatus;

  const ParsedBankTransaction({
    required this.bankCode,
    required this.bankName,
    this.accountSuffix,
    this.transactionReference,
    this.senderOrCounterparty,
    required this.amount,
    this.currency = 'ETB',
    required this.direction,
    required this.transactionType,
    required this.transactionDate,
    this.availableBalance,
    this.fee,
    required this.confidenceScore,
    required this.parsingStatus,
    this.rawMessage,
    required this.fingerprint,
    this.failureReason,
    this.isDuplicateCandidate = false,
    this.duplicateMatchId,
    this.reviewStatus = SmsReviewStatus.needsReview,
    this.senderName,
    this.senderAccountMasked,
    this.sourceBank,
    this.receiverName,
    this.receiverAccountMasked,
    this.destinationBank,
    this.matchedAccountId,
    this.matchedAccountName,
    this.matchedAccountMasked,
    this.accountMatchStatus = AccountMatchStatus.unmatched,
  });

  /// Display string for who sent the money
  String get displaySenderName => senderName ?? senderOrCounterparty ?? 'Not provided by bank SMS';

  /// Display string for who received the money
  String get displayReceiverName => receiverName ?? senderOrCounterparty ?? 'Not provided by bank SMS';

  bool get isCredit => direction == BankTransactionDirection.income;
  DateTime get timestamp => transactionDate;

  /// Display string for destination bank
  String get displayDestinationBank => destinationBank ?? 'Not provided by bank SMS';

  /// Display string for source bank
  String get displaySourceBank => sourceBank ?? bankName;

  /// Factory for an unparseable or unsupported SMS message
  factory ParsedBankTransaction.unsupported({
    required String bankCode,
    required String bankName,
    required String reason,
    String? rawMessage,
    DateTime? timestamp,
  }) {
    return ParsedBankTransaction(
      bankCode: bankCode,
      bankName: bankName,
      amount: 0.0,
      direction: BankTransactionDirection.unknown,
      transactionType: BankTransactionType.other,
      transactionDate: timestamp ?? DateTime.now(),
      confidenceScore: 0.0,
      parsingStatus: ParsingStatus.unsupported,
      rawMessage: rawMessage,
      fingerprint: '',
      failureReason: reason,
    );
  }

  /// Factory for OTP, PIN, or authentication messages that must be ignored
  factory ParsedBankTransaction.ignoredOtp({
    required String bankCode,
    required String bankName,
    String? rawMessage,
    DateTime? timestamp,
  }) {
    return ParsedBankTransaction(
      bankCode: bankCode,
      bankName: bankName,
      amount: 0.0,
      direction: BankTransactionDirection.unknown,
      transactionType: BankTransactionType.other,
      transactionDate: timestamp ?? DateTime.now(),
      confidenceScore: 1.0,
      parsingStatus: ParsingStatus.ignoredOtp,
      rawMessage: null, // Zero retention of sensitive security codes
      fingerprint: '',
      failureReason: 'Authentication code or OTP message ignored for security.',
    );
  }

  /// Factory for advertisements or non-transactional notices
  factory ParsedBankTransaction.ignoredSpam({
    required String bankCode,
    required String bankName,
    required String reason,
    String? rawMessage,
    DateTime? timestamp,
  }) {
    return ParsedBankTransaction(
      bankCode: bankCode,
      bankName: bankName,
      amount: 0.0,
      direction: BankTransactionDirection.unknown,
      transactionType: BankTransactionType.other,
      transactionDate: timestamp ?? DateTime.now(),
      confidenceScore: 0.0,
      parsingStatus: ParsingStatus.ignoredSpam,
      rawMessage: rawMessage,
      fingerprint: '',
      failureReason: reason,
    );
  }

  /// Factory for invalid transaction data (e.g. negative amount, corrupt format)
  factory ParsedBankTransaction.invalid({
    required String bankCode,
    required String bankName,
    required String reason,
    String? rawMessage,
    DateTime? timestamp,
  }) {
    return ParsedBankTransaction(
      bankCode: bankCode,
      bankName: bankName,
      amount: 0.0,
      direction: BankTransactionDirection.unknown,
      transactionType: BankTransactionType.other,
      transactionDate: timestamp ?? DateTime.now(),
      confidenceScore: 0.0,
      parsingStatus: ParsingStatus.invalid,
      rawMessage: rawMessage,
      fingerprint: '',
      failureReason: reason,
    );
  }

  ParsedBankTransaction copyWith({
    String? bankCode,
    String? bankName,
    String? accountSuffix,
    String? transactionReference,
    String? senderOrCounterparty,
    double? amount,
    String? currency,
    BankTransactionDirection? direction,
    BankTransactionType? transactionType,
    DateTime? transactionDate,
    double? availableBalance,
    double? fee,
    double? confidenceScore,
    ParsingStatus? parsingStatus,
    String? rawMessage,
    String? fingerprint,
    String? failureReason,
    bool? isDuplicateCandidate,
    String? duplicateMatchId,
    SmsReviewStatus? reviewStatus,
    String? senderName,
    String? senderAccountMasked,
    String? sourceBank,
    String? receiverName,
    String? receiverAccountMasked,
    String? destinationBank,
    String? matchedAccountId,
    String? matchedAccountName,
    String? matchedAccountMasked,
    AccountMatchStatus? accountMatchStatus,
  }) {
    return ParsedBankTransaction(
      bankCode: bankCode ?? this.bankCode,
      bankName: bankName ?? this.bankName,
      accountSuffix: accountSuffix ?? this.accountSuffix,
      transactionReference: transactionReference ?? this.transactionReference,
      senderOrCounterparty: senderOrCounterparty ?? this.senderOrCounterparty,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      direction: direction ?? this.direction,
      transactionType: transactionType ?? this.transactionType,
      transactionDate: transactionDate ?? this.transactionDate,
      availableBalance: availableBalance ?? this.availableBalance,
      fee: fee ?? this.fee,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      parsingStatus: parsingStatus ?? this.parsingStatus,
      rawMessage: rawMessage ?? this.rawMessage,
      fingerprint: fingerprint ?? this.fingerprint,
      failureReason: failureReason ?? this.failureReason,
      isDuplicateCandidate: isDuplicateCandidate ?? this.isDuplicateCandidate,
      duplicateMatchId: duplicateMatchId ?? this.duplicateMatchId,
      reviewStatus: reviewStatus ?? this.reviewStatus,
      senderName: senderName ?? this.senderName,
      senderAccountMasked: senderAccountMasked ?? this.senderAccountMasked,
      sourceBank: sourceBank ?? this.sourceBank,
      receiverName: receiverName ?? this.receiverName,
      receiverAccountMasked: receiverAccountMasked ?? this.receiverAccountMasked,
      destinationBank: destinationBank ?? this.destinationBank,
      matchedAccountId: matchedAccountId ?? this.matchedAccountId,
      matchedAccountName: matchedAccountName ?? this.matchedAccountName,
      matchedAccountMasked: matchedAccountMasked ?? this.matchedAccountMasked,
      accountMatchStatus: accountMatchStatus ?? this.accountMatchStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bankCode': bankCode,
      'bankName': bankName,
      'accountSuffix': accountSuffix,
      'transactionReference': transactionReference,
      'senderOrCounterparty': senderOrCounterparty,
      'amount': amount,
      'currency': currency,
      'direction': direction.name,
      'transactionType': transactionType.name,
      'transactionDate': DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(transactionDate),
      'availableBalance': availableBalance,
      'fee': fee,
      'confidenceScore': confidenceScore,
      'parsingStatus': parsingStatus.name,
      'fingerprint': fingerprint,
      'failureReason': failureReason,
      'isDuplicateCandidate': isDuplicateCandidate,
      'duplicateMatchId': duplicateMatchId,
      'reviewStatus': reviewStatus.value,
      'senderName': senderName,
      'senderAccountMasked': senderAccountMasked,
      'sourceBank': sourceBank,
      'receiverName': receiverName,
      'receiverAccountMasked': receiverAccountMasked,
      'destinationBank': destinationBank,
      'matchedAccountId': matchedAccountId,
      'matchedAccountName': matchedAccountName,
      'matchedAccountMasked': matchedAccountMasked,
      'accountMatchStatus': accountMatchStatus.name,
    };
  }

  factory ParsedBankTransaction.fromJson(Map<String, dynamic> json) {
    return ParsedBankTransaction(
      bankCode: json['bankCode'] ?? '',
      bankName: json['bankName'] ?? '',
      accountSuffix: json['accountSuffix'],
      transactionReference: json['transactionReference'],
      senderOrCounterparty: json['senderOrCounterparty'],
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] ?? 'ETB',
      direction: BankTransactionDirection.values.firstWhere(
        (e) => e.name == json['direction'],
        orElse: () => BankTransactionDirection.unknown,
      ),
      transactionType: BankTransactionType.values.firstWhere(
        (e) => e.name == json['transactionType'],
        orElse: () => BankTransactionType.other,
      ),
      transactionDate: DateTime.tryParse(json['transactionDate']?.toString() ?? '') ??
          DateTime.now(),
      availableBalance: (json['availableBalance'] as num?)?.toDouble(),
      fee: (json['fee'] as num?)?.toDouble(),
      confidenceScore: (json['confidenceScore'] as num?)?.toDouble() ?? 0.0,
      parsingStatus: ParsingStatus.values.firstWhere(
        (e) => e.name == json['parsingStatus'],
        orElse: () => ParsingStatus.invalid,
      ),
      rawMessage: json['rawMessage'],
      fingerprint: json['fingerprint'] ?? '',
      failureReason: json['failureReason'],
      isDuplicateCandidate: json['isDuplicateCandidate'] == true,
      duplicateMatchId: json['duplicateMatchId'],
      reviewStatus: SmsReviewStatus.fromString(json['reviewStatus'] as String?),
      senderName: json['senderName'],
      senderAccountMasked: json['senderAccountMasked'],
      sourceBank: json['sourceBank'],
      receiverName: json['receiverName'],
      receiverAccountMasked: json['receiverAccountMasked'],
      destinationBank: json['destinationBank'],
      matchedAccountId: json['matchedAccountId'],
      matchedAccountName: json['matchedAccountName'],
      matchedAccountMasked: json['matchedAccountMasked'],
      accountMatchStatus: AccountMatchStatus.values.firstWhere(
        (e) => e.name == json['accountMatchStatus'],
        orElse: () => AccountMatchStatus.unmatched,
      ),
    );
  }
}
