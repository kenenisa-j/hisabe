import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../debts/domain/models/debt.dart';
import '../domain/models/reminder.dart';
import 'reminder_notification_helper.dart';

class ReminderRepository {
  final AppDatabase? _db;
  final String _userId;
  final NotificationService _notificationService;
  static const Uuid _uuid = Uuid();

  ReminderRepository({
    AppDatabase? db,
    String userId = 'local_user',
    NotificationService? notificationService,
  })  : _db = db,
        _userId = userId,
        _notificationService = notificationService ?? NotificationService();

  /// Fetch all active reminders from local database (auto-cleans any accidental duplicates)
  Future<List<ReminderModel>> getReminders() async {
    if (_db == null) return [];

    // Automatically clean up any existing duplicate reminders and cancel their orphan alarms
    await deduplicateAndCleanReminders();

    final rows = await (_db.select(_db.localReminders)
          ..where((r) => r.deletedAt.isNull())
          ..orderBy([
            (r) => OrderingTerm(expression: r.scheduledAt, mode: OrderingMode.asc),
          ]))
        .get();

    return rows.map(_mapToModel).toList();
  }

  /// Automatically inspects active reminders and removes redundant duplicates
  /// ensuring users never receive duplicate stacked notifications.
  Future<void> deduplicateAndCleanReminders() async {
    if (_db == null) return;
    try {
      final active = await (_db.select(_db.localReminders)
            ..where((r) =>
                r.userId.equals(_userId) &
                r.deletedAt.isNull() &
                r.isCompleted.equals(false)))
          .get();

      final seenKeys = <String, LocalReminder>{};
      final duplicatesToDelete = <LocalReminder>[];

      for (final r in active) {
        // Daily expense reminders have a single unique slot per user.
        // Reminders scheduled at the exact same hour:minute share a slot so users never get
        // 2 or 3 stacked alarms buzzing at the same minute!
        final timeKey = r.timeOfDay ??
            '${r.scheduledAt.hour.toString().padLeft(2, '0')}:${r.scheduledAt.minute.toString().padLeft(2, '0')}';
        final key = r.type == ReminderType.dailyExpense.value
            ? 'daily_expense'
            : timeKey;

        if (seenKeys.containsKey(key)) {
          final existing = seenKeys[key]!;
          final existingIsTrivial = existing.title.trim().toLowerCase() == 'ok' ||
              existing.title.trim().length < 3;
          final rIsTrivial = r.title.trim().toLowerCase() == 'ok' ||
              r.title.trim().length < 3;

          if (existingIsTrivial && !rIsTrivial) {
            duplicatesToDelete.add(existing);
            seenKeys[key] = r;
          } else if (rIsTrivial && !existingIsTrivial) {
            duplicatesToDelete.add(r);
          } else if (r.updatedAt.isAfter(existing.updatedAt)) {
            duplicatesToDelete.add(existing);
            seenKeys[key] = r;
          } else {
            duplicatesToDelete.add(r);
          }
        } else {
          seenKeys[key] = r;
        }
      }

      final now = DateTime.now();
      for (final dup in duplicatesToDelete) {
        await _notificationService.cancelNotification(dup.notificationId);
        await (_db.update(_db.localReminders)..where((r) => r.id.equals(dup.id)))
            .write(LocalRemindersCompanion(
          deletedAt: Value(now),
          isEnabled: const Value(false),
          syncStatus: const Value('pending_delete'),
          updatedAt: Value(now),
        ));
      }
    } catch (e) {
      debugPrint('[ReminderRepository] Deduplication error: $e');
    }
  }

  /// Fetch upcoming pending reminders
  Future<List<ReminderModel>> getUpcomingReminders() async {
    final all = await getReminders();
    return all.where((r) => r.isEnabled && !r.isCompleted).toList();
  }

  /// Create a new reminder with local persistence, notification scheduling & sync outbox
  Future<ReminderModel> createReminder({
    required String title,
    String? description,
    ReminderType type = ReminderType.custom,
    String? linkedEntityId,
    required DateTime scheduledAt,
    RepeatFrequency repeatFrequency = RepeatFrequency.none,
    String? timeOfDay,
    bool soundEnabled = true,
    bool vibrationEnabled = true,
  }) async {
    final cleanTitle = title.trim();
    final cleanDesc = (description != null && description.trim().isNotEmpty)
        ? description.trim()
        : null;
    final now = DateTime.now();

    if (_db != null) {
      // 1. Deduplication for Daily Expense Log:
      // A user should only have ONE active Daily Expense Log reminder.
      if (type == ReminderType.dailyExpense) {
        final existingDaily = await (_db.select(_db.localReminders)
              ..where((r) =>
                  r.userId.equals(_userId) &
                  r.type.equals(ReminderType.dailyExpense.value) &
                  r.deletedAt.isNull() &
                  r.isCompleted.equals(false)))
            .get();

        if (existingDaily.isNotEmpty) {
          final primary = existingDaily.first;
          // Cancel old notification
          await _notificationService.cancelNotification(primary.notificationId);

          // Clean up any other duplicate daily reminders in DB
          for (int i = 1; i < existingDaily.length; i++) {
            await _notificationService.cancelNotification(existingDaily[i].notificationId);
            await (_db.update(_db.localReminders)..where((r) => r.id.equals(existingDaily[i].id)))
                .write(LocalRemindersCompanion(
              deletedAt: Value(now),
              isEnabled: const Value(false),
              syncStatus: const Value('pending_delete'),
              updatedAt: Value(now),
            ));
          }

          return updateReminder(
            reminderId: primary.id,
            title: cleanTitle.isNotEmpty ? cleanTitle : 'Daily Expense Log',
            description: cleanDesc,
            type: type,
            scheduledAt: scheduledAt,
            repeatFrequency: repeatFrequency,
            timeOfDay: timeOfDay,
            soundEnabled: soundEnabled,
            vibrationEnabled: vibrationEnabled,
          );
        }
      }

      // 2. Deduplication for same-time reminders:
      // If a user creates or taps multiple times for a reminder at the exact same hour/minute,
      // update the existing one instead of stacking 3 separate notifications!
      final existingAtTime = await (_db.select(_db.localReminders)
            ..where((r) =>
                r.userId.equals(_userId) &
                r.deletedAt.isNull() &
                r.isCompleted.equals(false)))
          .get();

      for (final existing in existingAtTime) {
        final matchesTime = (existing.timeOfDay != null && timeOfDay != null && existing.timeOfDay == timeOfDay) ||
            (existing.scheduledAt.hour == scheduledAt.hour && existing.scheduledAt.minute == scheduledAt.minute);

        if (matchesTime) {
          await _notificationService.cancelNotification(existing.notificationId);
          return updateReminder(
            reminderId: existing.id,
            title: cleanTitle.isNotEmpty ? cleanTitle : existing.title,
            description: cleanDesc ?? existing.description,
            type: type,
            scheduledAt: scheduledAt,
            repeatFrequency: repeatFrequency,
            timeOfDay: timeOfDay,
            soundEnabled: soundEnabled,
            vibrationEnabled: vibrationEnabled,
          );
        }
      }
    }

    final reminderId = _uuid.v4();
    // Unique 31-bit integer for Android NotificationManager
    final notificationId = reminderId.hashCode.abs() % 2147483647;

    final model = ReminderModel(
      id: reminderId,
      userId: _userId,
      title: cleanTitle,
      description: cleanDesc,
      type: type,
      linkedEntityId: linkedEntityId,
      scheduledAt: scheduledAt,
      repeatFrequency: repeatFrequency,
      timeOfDay: timeOfDay,
      isEnabled: true,
      soundEnabled: soundEnabled,
      vibrationEnabled: vibrationEnabled,
      notificationId: notificationId,
      isCompleted: false,
      createdAt: now,
      updatedAt: now,
    );

    if (_db != null) {
      await _db.into(_db.localReminders).insert(
            LocalRemindersCompanion(
              id: Value(reminderId),
              userId: Value(_userId),
              title: Value(model.title),
              description: Value(model.description),
              type: Value(type.value),
              linkedEntityId: Value(linkedEntityId),
              scheduledAt: Value(scheduledAt),
              repeatFrequency: Value(repeatFrequency.value),
              timeOfDay: Value(timeOfDay),
              isEnabled: const Value(true),
              soundEnabled: Value(soundEnabled),
              vibrationEnabled: Value(vibrationEnabled),
              notificationId: Value(notificationId),
              isCompleted: const Value(false),
              syncStatus: const Value('pending_create'),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      // Queue for sync
      await _db.into(_db.localSyncQueue).insert(
            LocalSyncQueueCompanion(
              id: Value(_uuid.v4()),
              userId: Value(_userId),
              entityType: const Value('reminder'),
              entityId: Value(reminderId),
              action: const Value('create'),
              payload: Value(
                jsonEncode({
                  'id': reminderId,
                  'title': model.title,
                  'description': model.description,
                  'type': type.value,
                  'scheduledAt': scheduledAt.toIso8601String(),
                  'repeatFrequency': repeatFrequency.value,
                }),
              ),
              createdAt: Value(now),
            ),
          );
    }

    // Schedule notification in Android AlarmManager
    await _scheduleNotificationForModel(model);

    return model;
  }

  /// Update an existing reminder
  Future<ReminderModel> updateReminder({
    required String reminderId,
    required String title,
    String? description,
    ReminderType? type,
    required DateTime scheduledAt,
    RepeatFrequency? repeatFrequency,
    String? timeOfDay,
    bool? soundEnabled,
    bool? vibrationEnabled,
  }) async {
    final now = DateTime.now();

    if (_db != null) {
      final existing = await (_db.select(_db.localReminders)
            ..where((r) => r.id.equals(reminderId)))
          .getSingleOrNull();

      if (existing != null) {
        // Cancel old scheduled notification
        await _notificationService.cancelNotification(existing.notificationId);

        await (_db.update(_db.localReminders)
              ..where((r) => r.id.equals(reminderId)))
            .write(
          LocalRemindersCompanion(
            title: Value(title.trim()),
            description: Value(description?.trim()),
            type: type != null ? Value(type.value) : const Value.absent(),
            scheduledAt: Value(scheduledAt),
            repeatFrequency: repeatFrequency != null
                ? Value(repeatFrequency.value)
                : const Value.absent(),
            timeOfDay: Value(timeOfDay),
            soundEnabled: soundEnabled != null ? Value(soundEnabled) : const Value.absent(),
            vibrationEnabled:
                vibrationEnabled != null ? Value(vibrationEnabled) : const Value.absent(),
            syncStatus: const Value('pending_update'),
            updatedAt: Value(now),
          ),
        );

        // Queue update in sync queue
        await _db.into(_db.localSyncQueue).insert(
              LocalSyncQueueCompanion(
                id: Value(_uuid.v4()),
                userId: Value(_userId),
                entityType: const Value('reminder'),
                entityId: Value(reminderId),
                action: const Value('update'),
                payload: Value(
                  jsonEncode({
                    'id': reminderId,
                    'title': title.trim(),
                    'scheduledAt': scheduledAt.toIso8601String(),
                  }),
                ),
                createdAt: Value(now),
              ),
            );

        final updatedRow = await (_db.select(_db.localReminders)
              ..where((r) => r.id.equals(reminderId)))
            .getSingle();

        final updatedModel = _mapToModel(updatedRow);

        // Reschedule with new parameters
        if (updatedModel.isEnabled && !updatedModel.isCompleted) {
          await _scheduleNotificationForModel(updatedModel);
        }

        return updatedModel;
      }
    }

    return createReminder(
      title: title,
      description: description,
      scheduledAt: scheduledAt,
    );
  }

  /// Toggle reminder enabled / paused status
  Future<void> toggleReminderEnabled(String reminderId, bool isEnabled) async {
    final now = DateTime.now();

    if (_db != null) {
      final existing = await (_db.select(_db.localReminders)
            ..where((r) => r.id.equals(reminderId)))
          .getSingleOrNull();

      if (existing != null) {
        await (_db.update(_db.localReminders)
              ..where((r) => r.id.equals(reminderId)))
            .write(
          LocalRemindersCompanion(
            isEnabled: Value(isEnabled),
            syncStatus: const Value('pending_update'),
            updatedAt: Value(now),
          ),
        );

        if (isEnabled && !existing.isCompleted) {
          await _scheduleNotificationForModel(_mapToModel(existing));
        } else {
          await _notificationService.cancelNotification(existing.notificationId);
        }
      }
    }
  }

  /// Mark reminder completed (e.g. bill paid or task finished)
  Future<void> markReminderCompleted(String reminderId, bool isCompleted) async {
    final now = DateTime.now();

    if (_db != null) {
      final existing = await (_db.select(_db.localReminders)
            ..where((r) => r.id.equals(reminderId)))
          .getSingleOrNull();

      if (existing != null) {
        await (_db.update(_db.localReminders)
              ..where((r) => r.id.equals(reminderId)))
            .write(
          LocalRemindersCompanion(
            isCompleted: Value(isCompleted),
            syncStatus: const Value('pending_update'),
            updatedAt: Value(now),
          ),
        );

        if (isCompleted) {
          await _notificationService.cancelNotification(existing.notificationId);
        } else if (existing.isEnabled) {
          await _scheduleNotificationForModel(_mapToModel(existing));
        }
      }
    }
  }

  /// Delete a reminder (soft delete + cancel notification)
  Future<void> deleteReminder(String reminderId) async {
    final now = DateTime.now();

    if (_db != null) {
      final existing = await (_db.select(_db.localReminders)
            ..where((r) => r.id.equals(reminderId)))
          .getSingleOrNull();

      if (existing != null) {
        await _notificationService.cancelNotification(existing.notificationId);

        await (_db.update(_db.localReminders)
              ..where((r) => r.id.equals(reminderId)))
            .write(
          LocalRemindersCompanion(
            deletedAt: Value(now),
            syncStatus: const Value('pending_delete'),
            updatedAt: Value(now),
          ),
        );

        await _db.into(_db.localSyncQueue).insert(
              LocalSyncQueueCompanion(
                id: Value(_uuid.v4()),
                userId: Value(_userId),
                entityType: const Value('reminder'),
                entityId: Value(reminderId),
                action: const Value('delete'),
                payload: Value(jsonEncode({'id': reminderId})),
                createdAt: Value(now),
              ),
            );
      }
    }
  }

  /// Automatically synchronizes a debt due date with reminders (Step 6 integration)
  Future<void> syncDebtReminder(Debt debt) async {
    if (_db == null || debt.dueDate == null) return;

    // Check if a linked reminder already exists for this debt
    final existing = await (_db.select(_db.localReminders)
          ..where((r) => r.linkedEntityId.equals(debt.id) & r.deletedAt.isNull()))
        .getSingleOrNull();

    if (debt.isSettled) {
      // If debt is settled, cancel any active reminder
      if (existing != null) {
        await markReminderCompleted(existing.id, true);
      }
      return;
    }

    final reminderTitle = debt.isIOwe
        ? 'Debt Due: Repay ${debt.personName}'
        : 'Collect Loan: ${debt.personName} owes you';
    final reminderDesc = '${debt.currency} ${debt.amount.toStringAsFixed(2)} is due today.';

    if (existing == null) {
      await createReminder(
        title: reminderTitle,
        description: reminderDesc,
        type: debt.isIOwe ? ReminderType.debt : ReminderType.loan,
        linkedEntityId: debt.id,
        scheduledAt: debt.dueDate!,
        repeatFrequency: RepeatFrequency.none,
      );
    } else {
      await updateReminder(
        reminderId: existing.id,
        title: reminderTitle,
        description: reminderDesc,
        scheduledAt: debt.dueDate!,
      );
    }
  }

  /// Automatically cancels linked reminders when a debt/bill is deleted or settled
  Future<void> cancelLinkedReminders(String entityId) async {
    if (_db == null) return;

    final existing = await (_db.select(_db.localReminders)
          ..where((r) => r.linkedEntityId.equals(entityId) & r.deletedAt.isNull()))
        .get();

    for (final r in existing) {
      await deleteReminder(r.id);
    }
  }

  /// Ensures every user (especially newly signed-up or logged-in accounts)
  /// has a clean, scheduled daily expense check-in reminder.
  Future<void> ensureDefaultDailyReminder() async {
    if (_db == null) return;
    try {
      // 1. Request notification permissions if on Android
      await _notificationService.requestPermissions();

      // 2. Clean up any accidental duplicate reminders first
      await deduplicateAndCleanReminders();

      // 3. Re-query after dedup to get surviving daily expense rows
      final existingDaily = await (_db.select(_db.localReminders)
            ..where((r) =>
                r.userId.equals(_userId) &
                r.type.equals(ReminderType.dailyExpense.value) &
                r.deletedAt.isNull() &
                r.isCompleted.equals(false) &
                r.isEnabled.equals(true)))
          .get();

      if (existingDaily.isEmpty) {
        // No daily reminder yet — create one
        final now = DateTime.now();
        final scheduled = DateTime(now.year, now.month, now.day, 20, 0);

        await createReminder(
          title: 'Daily Expense Log',
          description: 'Take 30 seconds to record today\'s cash and bank expenses. Keep your balances accurate!',
          type: ReminderType.dailyExpense,
          scheduledAt: scheduled,
          repeatFrequency: RepeatFrequency.daily,
          timeOfDay: '20:00',
        );
      } else {
        // Cancel all existing OS alarms for daily expense, then re-schedule only the first one
        // This prevents the double-notification when rescheduleAllActiveReminders() also fires
        for (final r in existingDaily) {
          await _notificationService.cancelNotification(r.notificationId);
        }
        // Re-schedule only the primary (first) surviving daily reminder
        final primary = _mapToModel(existingDaily.first);
        await _scheduleNotificationForModel(primary);
      }
    } catch (e) {
      debugPrint('[ReminderRepository] ensureDefaultDailyReminder error: $e');
    }
  }

  /// Reschedules all active reminders (Called on reboot, app start & timezone update).
  /// Daily expense reminders are handled separately by [ensureDefaultDailyReminder]
  /// to prevent duplicate OS alarms when both methods run at app start.
  Future<void> rescheduleAllActiveReminders() async {
    if (_db == null) return;

    // First deduplicate to ensure a clean slate
    await deduplicateAndCleanReminders();

    final rows = await (_db.select(_db.localReminders)
          ..where((r) =>
              r.deletedAt.isNull() &
              r.isEnabled.equals(true) &
              r.isCompleted.equals(false)))
        .get();

    // Track which daily expense notification IDs we've already scheduled so we
    // never fire the same OS alarm slot twice
    final scheduledDailyIds = <int>{};

    for (final row in rows) {
      final model = _mapToModel(row);
      if (model.type == ReminderType.dailyExpense) {
        // Only schedule the first daily expense alarm; skip all duplicates
        if (scheduledDailyIds.isNotEmpty) {
          await _notificationService.cancelNotification(model.notificationId);
          continue;
        }
        scheduledDailyIds.add(model.notificationId);
      }
      await _scheduleNotificationForModel(model);
    }
  }

  Future<void> _scheduleNotificationForModel(ReminderModel model) async {
    final channel = model.type == ReminderType.dailyExpense
        ? NotificationService.channelDaily
        : (model.isOverdue
            ? NotificationService.channelUrgent
            : NotificationService.channelReminders);

    final title = ReminderNotificationHelper.formatTitle(model);
    final body = ReminderNotificationHelper.formatBody(model);

    switch (model.repeatFrequency) {
      case RepeatFrequency.daily:
        final parts = (model.timeOfDay ?? '20:00').split(':');
        final hour = int.tryParse(parts.first) ?? 20;
        final minute = int.tryParse(parts.last) ?? 0;
        await _notificationService.scheduleDailyNotification(
          id: model.notificationId,
          title: title,
          body: body,
          hour: hour,
          minute: minute,
          channelId: channel,
          sound: model.soundEnabled,
          vibration: model.vibrationEnabled,
          payload: model.id,
        );
        break;

      case RepeatFrequency.weekly:
        await _notificationService.scheduleWeeklyNotification(
          id: model.notificationId,
          title: title,
          body: body,
          targetDate: model.scheduledAt,
          channelId: channel,
          sound: model.soundEnabled,
          vibration: model.vibrationEnabled,
          payload: model.id,
        );
        break;

      case RepeatFrequency.monthly:
        await _notificationService.scheduleMonthlyNotification(
          id: model.notificationId,
          title: title,
          body: body,
          targetDate: model.scheduledAt,
          channelId: channel,
          sound: model.soundEnabled,
          vibration: model.vibrationEnabled,
          payload: model.id,
        );
        break;

      case RepeatFrequency.none:
        await _notificationService.scheduleOneTimeNotification(
          id: model.notificationId,
          title: title,
          body: body,
          scheduledDate: model.scheduledAt,
          channelId: channel,
          sound: model.soundEnabled,
          vibration: model.vibrationEnabled,
          payload: model.id,
        );
        break;
    }
  }

  ReminderModel _mapToModel(LocalReminder r) {
    return ReminderModel(
      id: r.id,
      userId: r.userId,
      title: r.title,
      description: r.description,
      type: ReminderType.fromString(r.type),
      linkedEntityId: r.linkedEntityId,
      scheduledAt: r.scheduledAt,
      repeatFrequency: RepeatFrequency.fromString(r.repeatFrequency),
      timeOfDay: r.timeOfDay,
      isEnabled: r.isEnabled,
      soundEnabled: r.soundEnabled,
      vibrationEnabled: r.vibrationEnabled,
      notificationId: r.notificationId,
      isCompleted: r.isCompleted,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );
  }
}

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final userId = ref.watch(currentUserIdProvider);
  return ReminderRepository(db: db, userId: userId);
});
