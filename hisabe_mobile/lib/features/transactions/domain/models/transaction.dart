enum TransactionType {
  income('income', 'Income'),
  expense('expense', 'Expense'),
  transfer('transfer', 'Transfer');

  final String value;
  final String label;
  const TransactionType(this.value, this.label);

  static TransactionType fromString(String val) {
    switch (val.toLowerCase()) {
      case 'income':
        return TransactionType.income;
      case 'transfer':
        return TransactionType.transfer;
      case 'expense':
      default:
        return TransactionType.expense;
    }
  }
}

class TransactionModel {
  final String id;
  final double amount;
  final TransactionType type;
  final String category;
  final String? note;
  final DateTime date;
  final String accountId;
  final String? accountName;
  final String? destinationAccountId;
  final String? destinationAccountName;
  final String currency;

  const TransactionModel({
    required this.id,
    required this.amount,
    required this.type,
    required this.category,
    this.note,
    required this.date,
    required this.accountId,
    this.accountName,
    this.destinationAccountId,
    this.destinationAccountName,
    this.currency = 'ETB',
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate = DateTime.now();
    final rawDate = json['transaction_date'] ?? json['date'] ?? json['created_at'];
    if (rawDate != null) {
      parsedDate = DateTime.tryParse(rawDate.toString()) ?? DateTime.now();
    }

    final rawCategory = json['category_name'] ?? json['category'];
    final categoryStr = (rawCategory != null && rawCategory.toString().trim().isNotEmpty)
        ? rawCategory.toString().trim()
        : 'General';

    final rawNote = json['description'] ?? json['note'];
    final noteStr = (rawNote != null && rawNote.toString().trim().isNotEmpty)
        ? rawNote.toString().trim()
        : null;

    final rawAccountName = json['account_name'] ?? json['accountName'] ?? json['account']?['name'];

    return TransactionModel(
      id: json['id'] ?? json['_id'] ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      type: TransactionType.fromString(json['type'] ?? 'expense'),
      category: categoryStr,
      note: noteStr,
      date: parsedDate,
      accountId: json['account_id'] ?? json['accountId'] ?? json['account']?['id'] ?? '',
      accountName: rawAccountName?.toString(),
      destinationAccountId:
          json['destination_account_id'] ?? json['destinationAccountId'] ?? json['destinationAccount']?['id'],
      destinationAccountName:
          json['destination_account_name'] ?? json['destinationAccountName'] ?? json['destinationAccount']?['name'],
      currency: json['currency'] ?? 'ETB',
    );
  }

  // Computed getters
  bool get isIncome => type == TransactionType.income;
  String get categoryName => category;
  String? get description => note;
  String? get categoryIcon => null; // Reserved for future icon field from API
  DateTime get transactionDate => date;

  /// Extracts sender name from the note if present (e.g., 'From: Abebe Kebede')
  String? get senderName {
    if (note == null) return null;
    final fromMatch = RegExp(r'(?:From|Sender):\s*([^|]+)', caseSensitive: false).firstMatch(note!);
    if (fromMatch != null) return fromMatch.group(1)?.trim();
    if (isIncome) {
      final partyMatch = RegExp(r'Party:\s*([^|]+)', caseSensitive: false).firstMatch(note!);
      if (partyMatch != null) return partyMatch.group(1)?.trim();
    }
    return null;
  }

  /// Extracts recipient/receiver name from the note if present (e.g., 'To: Chala Lemma')
  String? get receiverName {
    if (note == null) return destinationAccountName;
    final toMatch = RegExp(r'(?:To|Recipient|Receiver):\s*([^|]+)', caseSensitive: false).firstMatch(note!);
    if (toMatch != null) return toMatch.group(1)?.trim();
    if (!isIncome && type != TransactionType.transfer) {
      final partyMatch = RegExp(r'Party:\s*([^|]+)', caseSensitive: false).firstMatch(note!);
      if (partyMatch != null) return partyMatch.group(1)?.trim();
    }
    return destinationAccountName;
  }

  /// Formatted party title for transaction lists and cards:
  /// - Income: 'From: <SenderName>'
  /// - Expense: 'To: <ReceiverName>'
  /// - Transfer: '<Source> → <Destination>'
  String get displayPartyName {
    if (type == TransactionType.transfer) {
      return '${accountName ?? "Account"} → ${destinationAccountName ?? "Account"}';
    }
    if (isIncome) {
      final sender = senderName;
      if (sender != null && sender.isNotEmpty) {
        return 'From: $sender';
      }
    } else {
      final receiver = receiverName;
      if (receiver != null && receiver.isNotEmpty) {
        return 'To: $receiver';
      }
    }
    return note != null && note!.trim().isNotEmpty ? note! : category;
  }
}
