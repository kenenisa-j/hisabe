class Account {
  final String id;
  final String name;
  final String type; // e.g. 'bank', 'cash', 'mobile_money'
  final double balance;
  final String currency;
  final bool isArchived;
  final String? accountNumber;
  final DateTime? createdAt;

  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.currency = 'ETB',
    this.isArchived = false,
    this.accountNumber,
    this.createdAt,
  });

  factory Account.fromJson(Map<String, dynamic> json) {
    return Account(
      id: json['id'] ?? json['_id'] ?? '',
      name: json['name'] ?? 'Account',
      type: json['type'] ?? 'bank',
      balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] ?? 'ETB',
      isArchived: json['is_archived'] ?? json['isArchived'] ?? false,
      accountNumber: json['account_number'] ?? json['accountNumber'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : (json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null),
    );
  }

  Account copyWith({
    String? id,
    String? name,
    String? type,
    double? balance,
    String? currency,
    bool? isArchived,
    String? accountNumber,
    DateTime? createdAt,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      currency: currency ?? this.currency,
      isArchived: isArchived ?? this.isArchived,
      accountNumber: accountNumber ?? this.accountNumber,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Represents the net flow (inflow - outflow) and balance of an individual bank or wallet account
class AccountNetFlow {
  final String accountId;
  final String accountName;
  final String accountType;
  final double currentBalance;
  final double totalIncome;
  final double totalExpense;
  final double netFlow; // totalIncome - totalExpense
  final String currency;

  const AccountNetFlow({
    required this.accountId,
    required this.accountName,
    required this.accountType,
    required this.currentBalance,
    required this.totalIncome,
    required this.totalExpense,
    required this.netFlow,
    this.currency = 'ETB',
  });
}
