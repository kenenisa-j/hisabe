import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/notifications/notification_service.dart';
import '../domain/models/savings_alert_settings.dart';
import '../domain/models/savings_calculation.dart';
import '../domain/models/savings_contribution.dart';
import '../domain/models/savings_goal.dart';
import '../domain/models/savings_milestone.dart';

class SavingsRepository {
  final ApiClient _apiClient;
  final AppDatabase? _db;
  final String _userId;
  final NotificationService _notificationService;
  static const Uuid _uuid = Uuid();

  SavingsRepository({
    required ApiClient apiClient,
    AppDatabase? db,
    String userId = 'local_user',
    NotificationService? notificationService,
  })  : _apiClient = apiClient,
        _db = db,
        _userId = userId,
        _notificationService = notificationService ?? NotificationService();

  /// Fetch all active savings goals. Reads from local Drift DB first and syncs with remote.
  Future<List<SavingsGoal>> getSavingsGoals() async {
    try {
      if (_db != null) {
        List<SavingsGoal> local;
        try {
          local = await _getLocalGoals();
        } catch (_) {
          local = [];
        }

        // Speculative background sync without blocking local UI
        _fetchRemoteGoals()
            .then((remote) => _upsertRemoteGoals(remote))
            .catchError((_) {});

        if (local.isNotEmpty) return local;

        // Local DB empty — return local immediately and sync speculatively in background
        _fetchRemoteGoals()
            .then((remote) => _upsertRemoteGoals(remote))
            .catchError((_) {});
        return local;
      }

      // No local DB — try remote, fall back to empty
      try {
        return await _fetchRemoteGoals().timeout(const Duration(seconds: 4));
      } catch (_) {
        return [];
      }
    } catch (_) {
      return [];
    }
  }

  /// Fetch a single savings goal by ID
  Future<SavingsGoal?> getGoalById(String goalId) async {
    if (_db == null) return null;
    final row = await (_db.select(_db.localSavingsGoals)..where((g) => g.id.equals(goalId))).getSingleOrNull();
    return row != null ? _mapLocalToModel(row) : null;
  }

  /// Create a new savings goal target with Phase 4 intelligence & reminder integration
  Future<SavingsGoal> createSavingsGoal({
    required String title,
    required double targetAmount,
    DateTime? startDate,
    DateTime? targetDate,
    String? accountId,
    String contributionFrequency = 'monthly',
    double plannedContribution = 0.0,
    String? note,
    String currency = 'ETB',
  }) async {
    final goalId = _uuid.v4();
    final now = DateTime.now();
    final resolvedStartDate = startDate ?? now;
    final resolvedTargetDate = targetDate ?? now.add(const Duration(days: 365));

    final localGoal = SavingsGoal(
      id: goalId,
      title: title.trim(),
      targetAmount: targetAmount,
      currentAmount: 0.0,
      startDate: resolvedStartDate,
      targetDate: resolvedTargetDate,
      accountId: accountId,
      contributionFrequency: contributionFrequency,
      plannedContribution: plannedContribution,
      status: 'active',
      currency: currency,
      note: (note != null && note.trim().isNotEmpty) ? note.trim() : null,
    );

    if (_db != null) {
      // 1. Insert local savings goal
      await _db.into(_db.localSavingsGoals).insert(
            LocalSavingsGoalsCompanion(
              id: Value(goalId),
              userId: Value(_userId),
              title: Value(title.trim()),
              targetAmount: Value(targetAmount),
              currentAmount: const Value(0.0),
              startDate: Value(resolvedStartDate),
              targetDate: Value(resolvedTargetDate),
              accountId: Value(accountId),
              contributionFrequency: Value(contributionFrequency),
              plannedContribution: Value(plannedContribution),
              status: const Value('active'),
              currency: Value(currency),
              note: Value(localGoal.note),
              syncStatus: const Value('pending_create'),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      // 2. Initialize default alert settings for this goal
      await _db.into(_db.localSavingsGoalAlertSettings).insert(
            LocalSavingsGoalAlertSettingsCompanion(
              id: Value(_uuid.v4()),
              goalId: Value(goalId),
              userId: Value(_userId),
              milestoneAlertsEnabled: const Value(true),
              contributionRemindersEnabled: const Value(true),
              behindScheduleAlertsEnabled: const Value(true),
              deadlineWarningsEnabled: const Value(true),
              aheadOfScheduleAlertsEnabled: const Value(true),
              reminderHour: const Value(9),
              reminderMinute: const Value(0),
              syncStatus: const Value('synced'),
              updatedAt: Value(now),
            ),
          );

      // 3. Queue in sync queue for Phase 2 sync
      await _db.into(_db.localSyncQueue).insert(
            LocalSyncQueueCompanion(
              id: Value(_uuid.v4()),
              userId: Value(_userId),
              entityType: const Value('savings_goal'),
              entityId: Value(goalId),
              action: const Value('create'),
              payload: Value(
                jsonEncode({
                  'id': goalId,
                  'title': title.trim(),
                  'targetAmount': targetAmount,
                  'startDate': resolvedStartDate.toIso8601String(),
                  'targetDate': resolvedTargetDate.toIso8601String(),
                  'accountId': accountId,
                  'contributionFrequency': contributionFrequency,
                  'plannedContribution': plannedContribution,
                  'status': 'active',
                  if (localGoal.note != null) 'note': localGoal.note,
                  'currency': currency,
                }),
              ),
              createdAt: Value(now),
            ),
          );

      // 4. Schedule recurring contribution reminder if planned contribution is set
      if (plannedContribution > 0) {
        await _scheduleContributionReminder(localGoal, 9, 0);
      }

      _tryRemoteCreate(
        goalId: goalId,
        title: title.trim(),
        targetAmount: targetAmount,
        targetDate: resolvedTargetDate,
        note: localGoal.note,
        currency: currency,
      );

      return localGoal;
    }

    final response = await _apiClient.post(
      '/savings-goals',
      data: {
        'title': title.trim(),
        'targetAmount': targetAmount,
        if (targetDate != null) 'targetDate': targetDate.toIso8601String(),
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        'currency': currency,
      },
    );

    final data = (response['data'] as Map<String, dynamic>?) ?? response;
    return SavingsGoal.fromJson(data);
  }

  /// Allocate funds from a source account toward a specific savings goal
  /// Intelligently checks and fires 25%, 50%, 75%, 100% milestone alerts
  Future<SavingsGoal> contributeToGoal({
    required String goalId,
    required String accountId,
    required double amount,
    String? note,
  }) async {
    final now = DateTime.now();

    if (_db != null) {
      // 1. Fetch current goal record
      final goalRow = await (_db.select(_db.localSavingsGoals)..where((g) => g.id.equals(goalId))).getSingleOrNull();

      if (goalRow == null) {
        throw Exception('Savings goal not found');
      }

      final previousAmount = goalRow.currentAmount;
      final newCurrentAmount = previousAmount + amount;
      final isCompleted = newCurrentAmount >= goalRow.targetAmount;
      final newStatus = isCompleted ? 'completed' : goalRow.status;

      // 2. Update savings goal current amount and status
      await (_db.update(_db.localSavingsGoals)..where((g) => g.id.equals(goalId))).write(
        LocalSavingsGoalsCompanion(
          currentAmount: Value(newCurrentAmount),
          status: Value(newStatus),
          syncStatus: const Value('pending_update'),
          updatedAt: Value(now),
        ),
      );

      // 3. Deduct from local account balance (if account exists)
      try {
        final acc = await (_db.select(_db.localAccounts)..where((a) => a.id.equals(accountId))).getSingleOrNull();
        if (acc != null) {
          await (_db.update(_db.localAccounts)..where((a) => a.id.equals(accountId))).write(
            LocalAccountsCompanion(
              balance: Value(acc.balance - amount),
              updatedAt: Value(now),
            ),
          );
        }
      } catch (_) {}

      // 4. Record contribution in localSavingsContributions
      final contributionId = _uuid.v4();
      try {
        await _db.into(_db.localSavingsContributions).insert(
              LocalSavingsContributionsCompanion(
                id: Value(contributionId),
                userId: Value(_userId),
                goalId: Value(goalId),
                accountId: Value(accountId),
                amount: Value(amount),
                note: Value(note),
                contributionDate: Value(now),
                syncStatus: const Value('pending_create'),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      } catch (_) {}

      // 5. Record expense transaction in transaction ledger
      try {
        final txId = _uuid.v4();
        await _db.into(_db.localTransactions).insert(
              LocalTransactionsCompanion(
                id: Value(txId),
                userId: Value(_userId),
                accountId: Value(accountId),
                categoryName: const Value('Savings Contribution'),
                amount: Value(amount),
                type: const Value('expense'),
                currency: const Value('ETB'),
                note: Value(note ?? 'Deposit to ${goalRow.title}'),
                transactionDate: Value(now),
                syncStatus: const Value('pending_create'),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      } catch (_) {}

      // 6. Queue contribution for Phase 2 sync
      await _db.into(_db.localSyncQueue).insert(
            LocalSyncQueueCompanion(
              id: Value(_uuid.v4()),
              userId: Value(_userId),
              entityType: const Value('savings_contribution'),
              entityId: Value(contributionId),
              action: const Value('create'),
              payload: Value(
                jsonEncode({
                  'goalId': goalId,
                  'accountId': accountId,
                  'amount': amount,
                  if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
                }),
              ),
              createdAt: Value(now),
            ),
          );

      // 7. Check and trigger milestones (25%, 50%, 75%, 100%)
      final updatedGoal = _mapLocalToModel(goalRow).copyWith(
        currentAmount: newCurrentAmount,
        status: newStatus,
      );

      await _evaluateAndTriggerMilestones(updatedGoal);

      _tryRemoteContribute(
        goalId: goalId,
        accountId: accountId,
        amount: amount,
        note: note,
      );

      return updatedGoal;
    }

    final response = await _apiClient.post(
      '/savings-goals/$goalId/contribute',
      data: {
        'accountId': accountId,
        'amount': amount,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );

    final data = (response['data'] as Map<String, dynamic>?) ?? response;
    return SavingsGoal.fromJson(data);
  }

  /// Automatically evaluates milestones (25%, 50%, 75%, 100%) and triggers notifications once per milestone
  Future<void> _evaluateAndTriggerMilestones(SavingsGoal goal) async {
    if (_db == null || goal.targetAmount <= 0) return;

    final pct = goal.percentage;
    final now = DateTime.now();

    // Check alert preferences
    final alertSettings = await getGoalAlertSettings(goal.id);
    if (!alertSettings.milestoneAlertsEnabled) return;

    // Check each milestone threshold
    const milestones = [25, 50, 75, 100];
    for (final m in milestones) {
      final threshold = m / 100.0;
      if (pct >= threshold) {
        // Check if already notified
        final existing = await (_db.select(_db.localSavingsGoalMilestones)
              ..where((row) => row.goalId.equals(goal.id) & row.milestonePercentage.equals(m)))
            .getSingleOrNull();

        if (existing == null || existing.notifiedAt == null) {
          // Record milestone in database
          if (existing == null) {
            await _db.into(_db.localSavingsGoalMilestones).insert(
                  LocalSavingsGoalMilestonesCompanion(
                    id: Value(_uuid.v4()),
                    goalId: Value(goal.id),
                    userId: Value(_userId),
                    milestonePercentage: Value(m),
                    reachedAt: Value(now),
                    notifiedAt: Value(now),
                    syncStatus: const Value('synced'),
                  ),
                );
          } else {
            await (_db.update(_db.localSavingsGoalMilestones)
                  ..where((row) => row.id.equals(existing.id)))
                .write(
              LocalSavingsGoalMilestonesCompanion(
                notifiedAt: Value(now),
              ),
            );
          }

          // Trigger local notification via Phase 3 Notification Engine
          final notifId = _getMilestoneNotificationId(goal.id, m);
          if (m == 100) {
            await _notificationService.showInstantNotification(
              id: notifId,
              title: '🏆 Goal Completed!',
              body: 'Congratulations! You reached your ${goal.title} target of ETB ${goal.targetAmount.toStringAsFixed(0)}!',
              channelId: NotificationService.channelReminders,
            );
          } else {
            await _notificationService.showInstantNotification(
              id: notifId,
              title: '🎯 Milestone Reached ($m%)!',
              body: 'You\'ve saved ETB ${goal.currentAmount.toStringAsFixed(0)} (${m}%) toward your ${goal.title} goal.',
              channelId: NotificationService.channelReminders,
            );
          }
        }
      }
    }
  }

  /// Fetch all confirmed contributions for a goal
  Future<List<SavingsContribution>> getGoalContributions(String goalId) async {
    if (_db == null) return [];

    final rows = await (_db.select(_db.localSavingsContributions)
          ..where((c) => c.goalId.equals(goalId) & c.deletedAt.isNull())
          ..orderBy([(c) => OrderingTerm(expression: c.contributionDate, mode: OrderingMode.desc)]))
        .get();

    // Query account names for UI presentation
    final accounts = await (_db.select(_db.localAccounts)..where((a) => a.deletedAt.isNull())).get();
    final accountMap = {for (final a in accounts) a.id: a.name};

    return rows.map((r) {
      return SavingsContribution(
        id: r.id,
        goalId: r.goalId,
        accountId: r.accountId,
        accountName: accountMap[r.accountId] ?? 'Account',
        amount: r.amount,
        note: r.note,
        contributionDate: r.contributionDate,
      );
    }).toList();
  }

  /// Get milestone statuses for a goal (25%, 50%, 75%, 100%)
  Future<List<SavingsMilestoneStatus>> getGoalMilestones(String goalId) async {
    final goal = await getGoalById(goalId);
    if (goal == null) return [];

    Map<int, DateTime?> reachedMap = {};
    Map<int, DateTime?> notifiedMap = {};

    if (_db != null) {
      final rows = await (_db.select(_db.localSavingsGoalMilestones)..where((m) => m.goalId.equals(goalId))).get();
      for (final r in rows) {
        reachedMap[r.milestonePercentage] = r.reachedAt;
        notifiedMap[r.milestonePercentage] = r.notifiedAt;
      }
    }

    return SavingsMilestoneStatus.evaluateAll(
      currentPercentage: goal.percentage,
      existingReached: reachedMap,
      existingNotified: notifiedMap,
    );
  }

  /// Fetch user alert preferences for a specific savings goal
  Future<SavingsGoalAlertSettingsModel> getGoalAlertSettings(String goalId) async {
    if (_db != null) {
      final row = await (_db.select(_db.localSavingsGoalAlertSettings)..where((s) => s.goalId.equals(goalId))).getSingleOrNull();
      if (row != null) {
        return SavingsGoalAlertSettingsModel(
          id: row.id,
          goalId: row.goalId,
          userId: row.userId,
          milestoneAlertsEnabled: row.milestoneAlertsEnabled,
          contributionRemindersEnabled: row.contributionRemindersEnabled,
          behindScheduleAlertsEnabled: row.behindScheduleAlertsEnabled,
          deadlineWarningsEnabled: row.deadlineWarningsEnabled,
          aheadOfScheduleAlertsEnabled: row.aheadOfScheduleAlertsEnabled,
          reminderHour: row.reminderHour,
          reminderMinute: row.reminderMinute,
        );
      }
    }

    return SavingsGoalAlertSettingsModel(
      id: _uuid.v4(),
      goalId: goalId,
      userId: _userId,
    );
  }

  /// Update user alert settings for a savings goal
  Future<void> updateGoalAlertSettings(SavingsGoalAlertSettingsModel settings) async {
    final now = DateTime.now();

    if (_db != null) {
      await _db.into(_db.localSavingsGoalAlertSettings).insertOnConflictUpdate(
            LocalSavingsGoalAlertSettingsCompanion(
              id: Value(settings.id),
              goalId: Value(settings.goalId),
              userId: Value(_userId),
              milestoneAlertsEnabled: Value(settings.milestoneAlertsEnabled),
              contributionRemindersEnabled: Value(settings.contributionRemindersEnabled),
              behindScheduleAlertsEnabled: Value(settings.behindScheduleAlertsEnabled),
              deadlineWarningsEnabled: Value(settings.deadlineWarningsEnabled),
              aheadOfScheduleAlertsEnabled: Value(settings.aheadOfScheduleAlertsEnabled),
              reminderHour: Value(settings.reminderHour),
              reminderMinute: Value(settings.reminderMinute),
              syncStatus: const Value('synced'),
              updatedAt: Value(now),
            ),
          );

      // Reschedule or cancel recurring contribution reminder according to updated settings
      final goal = await getGoalById(settings.goalId);
      if (goal != null) {
        final reminderId = _getReminderNotificationId(goal.id);
        if (settings.contributionRemindersEnabled && goal.plannedContribution > 0 && !goal.isCompleted) {
          await _scheduleContributionReminder(goal, settings.reminderHour, settings.reminderMinute);
        } else {
          await _notificationService.cancelNotification(reminderId);
        }
      }
    }
  }

  /// Update an existing savings goal
  Future<SavingsGoal> updateSavingsGoal({
    required String goalId,
    required String title,
    required double targetAmount,
    DateTime? startDate,
    DateTime? targetDate,
    String? accountId,
    String? contributionFrequency,
    double? plannedContribution,
    String? status,
    String? note,
  }) async {
    final now = DateTime.now();

    if (_db != null) {
      await (_db.update(_db.localSavingsGoals)..where((g) => g.id.equals(goalId))).write(
        LocalSavingsGoalsCompanion(
          title: Value(title.trim()),
          targetAmount: Value(targetAmount),
          startDate: startDate != null ? Value(startDate) : const Value.absent(),
          targetDate: targetDate != null ? Value(targetDate) : const Value.absent(),
          accountId: accountId != null ? Value(accountId) : const Value.absent(),
          contributionFrequency: contributionFrequency != null ? Value(contributionFrequency) : const Value.absent(),
          plannedContribution: plannedContribution != null ? Value(plannedContribution) : const Value.absent(),
          status: status != null ? Value(status) : const Value.absent(),
          note: note != null ? Value(note.trim()) : const Value.absent(),
          syncStatus: const Value('pending_update'),
          updatedAt: Value(now),
        ),
      );

      await _db.into(_db.localSyncQueue).insert(
            LocalSyncQueueCompanion(
              id: Value(_uuid.v4()),
              userId: Value(_userId),
              entityType: const Value('savings_goal'),
              entityId: Value(goalId),
              action: const Value('update'),
              payload: Value(
                jsonEncode({
                  'id': goalId,
                  'title': title.trim(),
                  'targetAmount': targetAmount,
                  if (targetDate != null) 'targetDate': targetDate.toIso8601String(),
                  if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
                }),
              ),
              createdAt: Value(now),
            ),
          );

      _tryRemoteUpdate(
        goalId: goalId,
        title: title.trim(),
        targetAmount: targetAmount,
        targetDate: targetDate,
        note: note,
      );

      final row = await (_db.select(_db.localSavingsGoals)..where((g) => g.id.equals(goalId))).getSingle();
      final updated = _mapLocalToModel(row);

      // Reschedule contribution reminder if parameters changed
      final settings = await getGoalAlertSettings(goalId);
      if (settings.contributionRemindersEnabled && updated.plannedContribution > 0 && !updated.isCompleted) {
        await _scheduleContributionReminder(updated, settings.reminderHour, settings.reminderMinute);
      }

      return updated;
    }

    final response = await _apiClient.put(
      '/savings-goals/$goalId',
      data: {
        'title': title.trim(),
        'targetAmount': targetAmount,
        if (targetDate != null) 'targetDate': targetDate.toIso8601String(),
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );

    final data = (response['data'] as Map<String, dynamic>?) ?? response;
    return SavingsGoal.fromJson(data);
  }

  /// Pause, resume or cancel a savings goal
  Future<void> updateGoalStatus(String goalId, String newStatus) async {
    final now = DateTime.now();

    if (_db != null) {
      await (_db.update(_db.localSavingsGoals)..where((g) => g.id.equals(goalId))).write(
        LocalSavingsGoalsCompanion(
          status: Value(newStatus),
          syncStatus: const Value('pending_update'),
          updatedAt: Value(now),
        ),
      );

      final reminderId = _getReminderNotificationId(goalId);
      if (newStatus == 'paused' || newStatus == 'cancelled' || newStatus == 'completed') {
        await _notificationService.cancelNotification(reminderId);
      } else if (newStatus == 'active') {
        final goal = await getGoalById(goalId);
        if (goal != null && goal.plannedContribution > 0) {
          final settings = await getGoalAlertSettings(goalId);
          if (settings.contributionRemindersEnabled) {
            await _scheduleContributionReminder(goal, settings.reminderHour, settings.reminderMinute);
          }
        }
      }
    }
  }

  /// Delete an existing savings goal (soft-delete and cancel reminders)
  Future<void> deleteSavingsGoal(String goalId) async {
    final now = DateTime.now();

    if (_db != null) {
      await (_db.update(_db.localSavingsGoals)..where((g) => g.id.equals(goalId))).write(
        LocalSavingsGoalsCompanion(
          deletedAt: Value(now),
          syncStatus: const Value('pending_delete'),
          updatedAt: Value(now),
        ),
      );

      // Cancel any active alarms/notifications for this goal
      await _notificationService.cancelNotification(_getReminderNotificationId(goalId));
      for (final m in [25, 50, 75, 100]) {
        await _notificationService.cancelNotification(_getMilestoneNotificationId(goalId, m));
      }

      await _db.into(_db.localSyncQueue).insert(
            LocalSyncQueueCompanion(
              id: Value(_uuid.v4()),
              userId: Value(_userId),
              entityType: const Value('savings_goal'),
              entityId: Value(goalId),
              action: const Value('delete'),
              payload: Value(jsonEncode({'id': goalId})),
              createdAt: Value(now),
            ),
          );

      _tryRemoteDelete(goalId);
      return;
    }

    await _apiClient.delete('/savings-goals/$goalId');
  }

  // --- Notification Scheduling Helper Methods ---

  Future<void> _scheduleContributionReminder(SavingsGoal goal, int hour, int minute) async {
    final notifId = _getReminderNotificationId(goal.id);
    final planned = goal.plannedContribution.toStringAsFixed(0);
    final frequency = goal.contributionFrequency.toLowerCase();

    final title = 'Savings Reminder: ${goal.title}';
    final body = 'Your $frequency planned contribution of ETB $planned is due for your ${goal.title} goal.';

    if (frequency == 'daily') {
      await _notificationService.scheduleDailyNotification(
        id: notifId,
        title: title,
        body: body,
        hour: hour,
        minute: minute,
        channelId: NotificationService.channelReminders,
      );
    } else if (frequency == 'weekly') {
      await _notificationService.scheduleWeeklyNotification(
        id: notifId,
        title: title,
        body: body,
        targetDate: DateTime(2026, 1, 5, hour, minute), // Monday trigger
        channelId: NotificationService.channelReminders,
      );
    } else {
      // Monthly default (1st day of month)
      await _notificationService.scheduleMonthlyNotification(
        id: notifId,
        title: title,
        body: body,
        targetDate: DateTime(2026, 1, 1, hour, minute),
        channelId: NotificationService.channelReminders,
      );
    }
  }

  int _getReminderNotificationId(String goalId) {
    return (goalId.hashCode.abs() % 1000000) + 100000;
  }

  int _getMilestoneNotificationId(String goalId, int percentage) {
    return (goalId.hashCode.abs() % 1000000) + 200000 + percentage;
  }

  // --- Internal Helpers ---

  Future<List<SavingsGoal>> _fetchRemoteGoals() async {
    final response = await _apiClient.get('/savings-goals');
    final data = response['data'] as List? ?? response as List? ?? [];
    return data.map((json) => SavingsGoal.fromJson(json)).toList();
  }

  Future<List<SavingsGoal>> _getLocalGoals() async {
    if (_db == null) return [];

    final rows = await (_db.select(_db.localSavingsGoals)
          ..where((g) => g.deletedAt.isNull() & (g.userId.equals(_userId) | g.userId.equals('local_user'))))
        .get();
    return rows.map(_mapLocalToModel).toList();
  }

  Future<void> _upsertRemoteGoals(List<SavingsGoal> remoteList) async {
    if (_db == null || remoteList.isEmpty) return;
    final now = DateTime.now();

    for (final g in remoteList) {
      final local = await (_db.select(_db.localSavingsGoals)..where((row) => row.id.equals(g.id))).getSingleOrNull();

      if (local == null) {
        await _db.into(_db.localSavingsGoals).insert(
              LocalSavingsGoalsCompanion(
                id: Value(g.id),
                userId: Value(_userId),
                title: Value(g.title),
                targetAmount: Value(g.targetAmount),
                currentAmount: Value(g.currentAmount),
                startDate: Value(g.startDate),
                targetDate: Value(g.targetDate),
                accountId: Value(g.accountId),
                contributionFrequency: Value(g.contributionFrequency),
                plannedContribution: Value(g.plannedContribution),
                status: Value(g.status),
                currency: Value(g.currency),
                note: Value(g.note),
                syncStatus: const Value('synced'),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      } else if (local.syncStatus == 'synced') {
        await (_db.update(_db.localSavingsGoals)..where((row) => row.id.equals(g.id))).write(
          LocalSavingsGoalsCompanion(
            title: Value(g.title),
            targetAmount: Value(g.targetAmount),
            currentAmount: Value(g.currentAmount),
            targetDate: Value(g.targetDate),
            note: Value(g.note),
            updatedAt: Value(now),
          ),
        );
      }
    }
  }

  SavingsGoal _mapLocalToModel(LocalSavingsGoal r) {
    return SavingsGoal(
      id: r.id,
      title: r.title,
      targetAmount: r.targetAmount,
      currentAmount: r.currentAmount,
      startDate: r.startDate,
      targetDate: r.targetDate,
      accountId: r.accountId,
      contributionFrequency: r.contributionFrequency,
      plannedContribution: r.plannedContribution,
      status: r.status,
      currency: r.currency,
      note: r.note,
    );
  }

  void _tryRemoteCreate({
    required String goalId,
    required String title,
    required double targetAmount,
    required DateTime targetDate,
    String? note,
    required String currency,
  }) {
    _apiClient
        .post(
          '/savings-goals',
          data: {
            'title': title,
            'targetAmount': targetAmount,
            'targetDate': targetDate.toIso8601String(),
            if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
            'currency': currency,
          },
        )
        .then((_) {
          if (_db != null) {
            (_db.update(_db.localSavingsGoals)..where((g) => g.id.equals(goalId))).write(
              const LocalSavingsGoalsCompanion(syncStatus: Value('synced')),
            );
          }
        })
        .catchError((_) {});
  }

  void _tryRemoteContribute({
    required String goalId,
    required String accountId,
    required double amount,
    String? note,
  }) {
    _apiClient
        .post(
          '/savings-goals/$goalId/contribute',
          data: {
            'accountId': accountId,
            'amount': amount,
            if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          },
        )
        .catchError((_) {});
  }

  void _tryRemoteUpdate({
    required String goalId,
    required String title,
    required double targetAmount,
    DateTime? targetDate,
    String? note,
  }) {
    _apiClient
        .put(
          '/savings-goals/$goalId',
          data: {
            'title': title,
            'targetAmount': targetAmount,
            if (targetDate != null) 'targetDate': targetDate.toIso8601String(),
            if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          },
        )
        .then((_) {
          if (_db != null) {
            (_db.update(_db.localSavingsGoals)..where((g) => g.id.equals(goalId))).write(
              const LocalSavingsGoalsCompanion(syncStatus: Value('synced')),
            );
          }
        })
        .catchError((_) {});
  }

  void _tryRemoteDelete(String goalId) {
    _apiClient
        .delete('/savings-goals/$goalId')
        .then((_) {
          if (_db != null) {
            (_db.delete(_db.localSavingsGoals)..where((g) => g.id.equals(goalId))).go();
          }
        })
        .catchError((_) {});
  }
}

final savingsRepositoryProvider = Provider<SavingsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final db = ref.watch(appDatabaseProvider);
  final userId = ref.watch(currentUserIdProvider);
  return SavingsRepository(apiClient: apiClient, db: db, userId: userId);
});

final savingsGoalsProvider = FutureProvider.autoDispose<List<SavingsGoal>>((ref) async {
  final repository = ref.watch(savingsRepositoryProvider);
  try {
    return await repository.getSavingsGoals();
  } catch (_) {
    return [];
  }
});

/// Stream/Future provider for contributions of a single goal
final goalContributionsProvider =
    FutureProvider.autoDispose.family<List<SavingsContribution>, String>((ref, goalId) async {
  final repository = ref.watch(savingsRepositoryProvider);
  return await repository.getGoalContributions(goalId);
});

/// Future provider for milestone evaluations of a single goal
final goalMilestonesProvider =
    FutureProvider.autoDispose.family<List<SavingsMilestoneStatus>, String>((ref, goalId) async {
  final repository = ref.watch(savingsRepositoryProvider);
  return await repository.getGoalMilestones(goalId);
});

/// Future provider for alert settings of a single goal
final goalAlertSettingsProvider =
    FutureProvider.autoDispose.family<SavingsGoalAlertSettingsModel, String>((ref, goalId) async {
  final repository = ref.watch(savingsRepositoryProvider);
  return await repository.getGoalAlertSettings(goalId);
});
