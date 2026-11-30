class TransactionFilter {
  final String? type; // 'income', 'expense', 'transfer', or null for all
  final String? accountId;
  final String? category;
  final DateTime? startDate;
  final DateTime? endDate;

  const TransactionFilter({
    this.type,
    this.accountId,
    this.category,
    this.startDate,
    this.endDate,
  });

  TransactionFilter copyWith({
    String? type,
    String? accountId,
    String? category,
    DateTime? startDate,
    DateTime? endDate,
    bool clearType = false,
    bool clearAccount = false,
    bool clearCategory = false,
    bool clearDates = false,
  }) {
    return TransactionFilter(
      type: clearType ? null : (type ?? this.type),
      accountId: clearAccount ? null : (accountId ?? this.accountId),
      category: clearCategory ? null : (category ?? this.category),
      startDate: clearDates ? null : (startDate ?? this.startDate),
      endDate: clearDates ? null : (endDate ?? this.endDate),
    );
  }

  bool get hasActiveFilters =>
      type != null ||
      accountId != null ||
      category != null ||
      startDate != null ||
      endDate != null;
}
