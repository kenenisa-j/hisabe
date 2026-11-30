import 'savings_calculation.dart';

class SavingsGoal {
  final String id;
  final String title;
  final double targetAmount;
  final double currentAmount;
  final DateTime? startDate;
  final DateTime targetDate;
  final String? accountId;
  final String contributionFrequency; // 'daily', 'weekly', 'biweekly', 'monthly', 'flexible'
  final double plannedContribution;
  final String status; // 'active', 'completed', 'paused', 'cancelled'
  final String currency;
  final String? note;

  const SavingsGoal({
    required this.id,
    required this.title,
    required this.targetAmount,
    required this.currentAmount,
    this.startDate,
    required this.targetDate,
    this.accountId,
    this.contributionFrequency = 'monthly',
    this.plannedContribution = 0.0,
    this.status = 'active',
    this.currency = 'ETB',
    this.note,
  });

  double get percentage =>
      targetAmount > 0 ? (currentAmount / targetAmount).clamp(0.0, 1.0) : 0.0;
  double get progressPercentage => percentage;
  bool get isCompleted => currentAmount >= targetAmount || status == 'completed';
  bool get isPaused => status == 'paused';
  bool get isCancelled => status == 'cancelled';
  double get remainingAmount =>
      (targetAmount - currentAmount).clamp(0.0, double.infinity);

  /// Computes authoritative smart calculation metrics
  SavingsCalculation get calculation => SavingsCalculation.compute(
        targetAmount: targetAmount,
        currentAmount: currentAmount,
        targetDate: targetDate,
        startDate: startDate,
        plannedContribution: plannedContribution,
        contributionFrequency: contributionFrequency,
      );

  SavingsGoal copyWith({
    String? id,
    String? title,
    double? targetAmount,
    double? currentAmount,
    DateTime? startDate,
    DateTime? targetDate,
    String? accountId,
    String? contributionFrequency,
    double? plannedContribution,
    String? status,
    String? currency,
    String? note,
  }) {
    return SavingsGoal(
      id: id ?? this.id,
      title: title ?? this.title,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      startDate: startDate ?? this.startDate,
      targetDate: targetDate ?? this.targetDate,
      accountId: accountId ?? this.accountId,
      contributionFrequency: contributionFrequency ?? this.contributionFrequency,
      plannedContribution: plannedContribution ?? this.plannedContribution,
      status: status ?? this.status,
      currency: currency ?? this.currency,
      note: note ?? this.note,
    );
  }

  factory SavingsGoal.fromJson(Map<String, dynamic> json) {
    DateTime? parsedStart;
    if (json['startDate'] != null || json['start_date'] != null) {
      try {
        parsedStart = DateTime.parse((json['startDate'] ?? json['start_date']).toString());
      } catch (_) {}
    }

    DateTime parsedTarget = DateTime.now();
    final rawTarget = json['targetDate'] ?? json['target_date'];
    if (rawTarget != null) {
      try {
        parsedTarget = DateTime.parse(rawTarget.toString());
      } catch (_) {}
    }

    return SavingsGoal(
      id: json['id'] ?? json['_id'] ?? '',
      title: json['title'] ?? json['name'] ?? 'Untitled Goal',
      targetAmount: (json['targetAmount'] as num?)?.toDouble() ??
          (json['target_amount'] as num?)?.toDouble() ??
          (json['target'] as num?)?.toDouble() ??
          0.0,
      currentAmount: (json['currentAmount'] as num?)?.toDouble() ??
          (json['current_amount'] as num?)?.toDouble() ??
          (json['current'] as num?)?.toDouble() ??
          0.0,
      startDate: parsedStart,
      targetDate: parsedTarget,
      accountId: json['accountId']?.toString() ?? json['account_id']?.toString(),
      contributionFrequency: json['contributionFrequency']?.toString() ??
          json['contribution_frequency']?.toString() ??
          'monthly',
      plannedContribution: (json['plannedContribution'] as num?)?.toDouble() ??
          (json['planned_contribution'] as num?)?.toDouble() ??
          0.0,
      status: json['status']?.toString() ?? 'active',
      currency: json['currency'] ?? 'ETB',
      note: json['note'] ?? json['description'],
    );
  }
}
