enum DebtType {
  iOwe('i_owe', 'I Owe'),
  owedToMe('owed_to_me', 'Owed to Me');

  final String value;
  final String label;
  const DebtType(this.value, this.label);

  static DebtType fromString(String value) {
    final lower = value.toLowerCase();
    if (lower == 'owed_by_me' || lower == 'i_owe') return DebtType.iOwe;
    if (lower == 'owed_to_me') return DebtType.owedToMe;
    return DebtType.values.firstWhere(
      (e) => e.value == lower || e.name == lower,
      orElse: () => DebtType.iOwe,
    );
  }
}

class Debt {
  final String id;
  final String personName;
  final double amount;
  final double paidAmount;
  final DebtType type;
  final DateTime? dueDate;
  final String currency;
  final String? note;
  final bool isSettled;

  const Debt({
    required this.id,
    required this.personName,
    required this.amount,
    required this.paidAmount,
    required this.type,
    this.dueDate,
    this.currency = 'ETB',
    this.note,
    required this.isSettled,
  });

  double get remainingAmount =>
      (amount - paidAmount).clamp(0.0, double.infinity);
  double get percentage =>
      amount > 0 ? (paidAmount / amount).clamp(0.0, 1.0) : 0.0;
  bool get isOverdue =>
      dueDate != null && !isSettled && DateTime.now().isAfter(dueDate!);
  bool get isIOwe => type == DebtType.iOwe;

  factory Debt.fromJson(Map<String, dynamic> json) {
    final rawDueDate = json['dueDate'] ?? json['due_date'];
    DateTime? parsedDueDate;
    if (rawDueDate != null) {
      try {
        parsedDueDate = DateTime.parse(rawDueDate.toString());
      } catch (_) {}
    }

    final totalAmount = (json['amount'] as num?)?.toDouble() ?? 0.0;
    final paidAmount = (json['paidAmount'] as num?)?.toDouble() ??
        (json['paid_amount'] as num?)?.toDouble() ??
        0.0;
    final isSettled = json['isSettled'] == true ||
        json['settled'] == true ||
        json['status'] == 'settled' ||
        paidAmount >= totalAmount;

    return Debt(
      id: json['id'] ?? json['_id'] ?? '',
      personName: json['personName'] ??
          json['person_name'] ??
          json['borrowerOrLender'] ??
          'Unknown Person',
      amount: totalAmount,
      paidAmount: paidAmount,
      type: DebtType.fromString(json['type']?.toString() ?? 'i_owe'),
      dueDate: parsedDueDate,
      currency: json['currency'] ?? 'ETB',
      note: json['note'] ?? json['notes'] ?? json['description'],
      isSettled: isSettled,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'personName': personName,
      'amount': amount,
      'paidAmount': paidAmount,
      'type': type.value,
      'dueDate': dueDate?.toIso8601String(),
      'currency': currency,
      'note': note,
      'isSettled': isSettled,
    };
  }
}
