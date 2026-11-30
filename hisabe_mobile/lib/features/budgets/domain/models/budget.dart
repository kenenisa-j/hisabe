class Budget {
  final String id;
  final String category;
  final double limit;
  final double spent;
  final String period; // e.g., 'monthly', 'weekly'
  final String currency;
  /// The month this budget was created for (1–12). Used to determine if the
  /// budget period is in the past.
  final int month;
  /// The year this budget was created for.
  final int year;

  const Budget({
    required this.id,
    required this.category,
    required this.limit,
    required this.spent,
    this.period = 'monthly',
    this.currency = 'ETB',
    int? month,
    int? year,
  })  : month = month ?? 0,
        year = year ?? 0;

  /// Display-safe category name — trims whitespace and falls back to empty.
  String get categoryDisplay => category.trim();

  double get percentage => limit > 0 ? (spent / limit).clamp(0.0, 1.5) : 0.0;
  bool get isExceeded => spent > limit;
  double get remaining => (limit - spent).clamp(0.0, double.infinity);

  /// True when this budget's month/year period is strictly before the current
  /// month. A budget created for the current month is never past.
  bool get isPastPeriod {
    if (month == 0 || year == 0) return false;
    final now = DateTime.now();
    if (year < now.year) return true;
    if (year == now.year && month < now.month) return true;
    return false;
  }

  factory Budget.fromJson(Map<String, dynamic> json) {
    return Budget(
      id: json['id'] ?? json['_id'] ?? '',
      category: json['category'] ?? json['categoryName'] ?? '',
      limit: (json['limit'] as num?)?.toDouble() ??
          (json['amount'] as num?)?.toDouble() ??
          0.0,
      spent: (json['spent'] as num?)?.toDouble() ??
          (json['spentAmount'] as num?)?.toDouble() ??
          0.0,
      period: json['period'] ?? 'monthly',
      currency: json['currency'] ?? 'ETB',
      month: (json['month'] as num?)?.toInt(),
      year: (json['year'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category,
      'limit': limit,
      'spent': spent,
      'period': period,
      'currency': currency,
      'month': month,
      'year': year,
    };
  }
}
