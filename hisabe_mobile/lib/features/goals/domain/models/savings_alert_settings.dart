class SavingsGoalAlertSettingsModel {
  final String id;
  final String goalId;
  final String userId;
  final bool milestoneAlertsEnabled;
  final bool contributionRemindersEnabled;
  final bool behindScheduleAlertsEnabled;
  final bool deadlineWarningsEnabled;
  final bool aheadOfScheduleAlertsEnabled;
  final int reminderHour;
  final int reminderMinute;

  const SavingsGoalAlertSettingsModel({
    required this.id,
    required this.goalId,
    required this.userId,
    this.milestoneAlertsEnabled = true,
    this.contributionRemindersEnabled = true,
    this.behindScheduleAlertsEnabled = true,
    this.deadlineWarningsEnabled = true,
    this.aheadOfScheduleAlertsEnabled = true,
    this.reminderHour = 9,
    this.reminderMinute = 0,
  });

  SavingsGoalAlertSettingsModel copyWith({
    String? id,
    String? goalId,
    String? userId,
    bool? milestoneAlertsEnabled,
    bool? contributionRemindersEnabled,
    bool? behindScheduleAlertsEnabled,
    bool? deadlineWarningsEnabled,
    bool? aheadOfScheduleAlertsEnabled,
    int? reminderHour,
    int? reminderMinute,
  }) {
    return SavingsGoalAlertSettingsModel(
      id: id ?? this.id,
      goalId: goalId ?? this.goalId,
      userId: userId ?? this.userId,
      milestoneAlertsEnabled: milestoneAlertsEnabled ?? this.milestoneAlertsEnabled,
      contributionRemindersEnabled: contributionRemindersEnabled ?? this.contributionRemindersEnabled,
      behindScheduleAlertsEnabled: behindScheduleAlertsEnabled ?? this.behindScheduleAlertsEnabled,
      deadlineWarningsEnabled: deadlineWarningsEnabled ?? this.deadlineWarningsEnabled,
      aheadOfScheduleAlertsEnabled: aheadOfScheduleAlertsEnabled ?? this.aheadOfScheduleAlertsEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
    );
  }
}
