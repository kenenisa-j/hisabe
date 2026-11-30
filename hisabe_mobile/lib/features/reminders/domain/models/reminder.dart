enum ReminderType {
  custom('custom', 'Custom Reminder'),
  dailyExpense('daily_expense', 'Daily Expense Log'),
  bill('bill', 'Bill Payment'),
  loan('loan', 'Loan Due'),
  debt('debt', 'Debt Due'),
  income('income', 'Expected Income');

  final String value;
  final String label;
  const ReminderType(this.value, this.label);

  static ReminderType fromString(String val) {
    return ReminderType.values.firstWhere(
      (e) => e.value == val,
      orElse: () => ReminderType.custom,
    );
  }
}

enum RepeatFrequency {
  none('none', 'Does not repeat'),
  daily('daily', 'Every day'),
  weekly('weekly', 'Every week'),
  monthly('monthly', 'Every month');

  final String value;
  final String label;
  const RepeatFrequency(this.value, this.label);

  static RepeatFrequency fromString(String val) {
    return RepeatFrequency.values.firstWhere(
      (e) => e.value == val,
      orElse: () => RepeatFrequency.none,
    );
  }
}

class ReminderModel {
  final String id;
  final String userId;
  final String title;
  final String? description;
  final ReminderType type;
  final String? linkedEntityId;
  final DateTime scheduledAt;
  final RepeatFrequency repeatFrequency;
  final String? timeOfDay; // HH:mm
  final bool isEnabled;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final int notificationId;
  final bool isCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ReminderModel({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    required this.type,
    this.linkedEntityId,
    required this.scheduledAt,
    required this.repeatFrequency,
    this.timeOfDay,
    this.isEnabled = true,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    required this.notificationId,
    this.isCompleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isUpcoming =>
      isEnabled && !isCompleted && scheduledAt.isAfter(DateTime.now());

  bool get isOverdue =>
      isEnabled &&
      !isCompleted &&
      repeatFrequency == RepeatFrequency.none &&
      scheduledAt.isBefore(DateTime.now());

  ReminderModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    ReminderType? type,
    String? linkedEntityId,
    DateTime? scheduledAt,
    RepeatFrequency? repeatFrequency,
    String? timeOfDay,
    bool? isEnabled,
    bool? soundEnabled,
    bool? vibrationEnabled,
    int? notificationId,
    bool? isCompleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ReminderModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      linkedEntityId: linkedEntityId ?? this.linkedEntityId,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      repeatFrequency: repeatFrequency ?? this.repeatFrequency,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      isEnabled: isEnabled ?? this.isEnabled,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      notificationId: notificationId ?? this.notificationId,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
