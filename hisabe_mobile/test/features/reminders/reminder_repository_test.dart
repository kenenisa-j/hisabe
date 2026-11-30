import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/core/database/app_database.dart';
import 'package:hisabe_mobile/core/notifications/notification_service.dart';
import 'package:hisabe_mobile/features/debts/domain/models/debt.dart';
import 'package:hisabe_mobile/features/reminders/data/reminder_repository.dart';
import 'package:hisabe_mobile/features/reminders/domain/models/reminder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ReminderRepository repository;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = ReminderRepository(
      db: db,
      userId: 'test_user_1',
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Phase 3 - ReminderRepository Offline Persistence Tests', () {
    test('1. Create reminder offline persists to Drift database and queues outbox sync', () async {
      final scheduledTime = DateTime.now().add(const Duration(days: 1));

      final reminder = await repository.createReminder(
        title: 'Electricity Bill',
        description: 'Pay monthly utility bill',
        type: ReminderType.bill,
        scheduledAt: scheduledTime,
        repeatFrequency: RepeatFrequency.monthly,
        soundEnabled: true,
        vibrationEnabled: true,
      );

      // Verify returned domain model
      expect(reminder.id.isNotEmpty, isTrue);
      expect(reminder.title, 'Electricity Bill');
      expect(reminder.type, ReminderType.bill);
      expect(reminder.repeatFrequency, RepeatFrequency.monthly);
      expect(reminder.isEnabled, isTrue);
      expect(reminder.isCompleted, isFalse);
      expect(reminder.notificationId, greaterThan(0));

      // Verify row in localReminders table
      final localRows = await (db.select(db.localReminders)..where((r) => r.id.equals(reminder.id))).get();
      expect(localRows.length, 1);
      final row = localRows.first;
      expect(row.title, 'Electricity Bill');
      expect(row.syncStatus, 'pending');
      expect(row.deletedAt, isNull);

      // Verify sync outbox queue operation
      final queueRows = await (db.select(db.localSyncQueue)..where((q) => q.entityId.equals(reminder.id))).get();
      expect(queueRows.length, 1);
      expect(queueRows.first.action, 'create');
      expect(queueRows.first.entityType, 'reminder');
    });

    test('2. Query reminders returns list and filters by user and non-deleted', () async {
      final now = DateTime.now();

      await repository.createReminder(
        title: 'Morning Expense Review',
        type: ReminderType.dailyExpense,
        scheduledAt: now.add(const Duration(hours: 2)),
        repeatFrequency: RepeatFrequency.daily,
      );

      await repository.createReminder(
        title: 'Loan Repayment Due',
        type: ReminderType.loan,
        scheduledAt: now.add(const Duration(days: 3)),
        repeatFrequency: RepeatFrequency.none,
      );

      final reminders = await repository.getReminders();
      expect(reminders.length, 2);

      final upcoming = await repository.getUpcomingReminders();
      expect(upcoming.length, 2);
    });

    test('3. Update reminder modifies local database and queues UPDATE sync', () async {
      final created = await repository.createReminder(
        title: 'Original Title',
        type: ReminderType.custom,
        scheduledAt: DateTime.now().add(const Duration(days: 2)),
      );

      final updated = await repository.updateReminder(
        reminderId: created.id,
        title: 'Updated Title',
        description: 'Updated Description',
        scheduledAt: DateTime.now().add(const Duration(days: 3)),
        repeatFrequency: RepeatFrequency.weekly,
      );

      expect(updated.title, 'Updated Title');
      expect(updated.description, 'Updated Description');
      expect(updated.repeatFrequency, RepeatFrequency.weekly);

      // Verify row updated in Drift
      final row = await (db.select(db.localReminders)..where((r) => r.id.equals(created.id))).getSingle();
      expect(row.title, 'Updated Title');
      expect(row.description, 'Updated Description');
      expect(row.repeatFrequency, 'weekly');

      // Verify outbox queue has update action
      final updateOps = await (db.select(db.localSyncQueue)
            ..where((q) => q.entityId.equals(created.id) & q.action.equals('update')))
          .get();
      expect(updateOps.isNotEmpty, isTrue);
    });

    test('4. Toggle pause and resume updates isEnabled status', () async {
      final created = await repository.createReminder(
        title: 'Weekly Budget Check',
        type: ReminderType.custom,
        scheduledAt: DateTime.now().add(const Duration(days: 5)),
        repeatFrequency: RepeatFrequency.weekly,
      );

      expect(created.isEnabled, isTrue);

      // Pause
      await repository.toggleReminderEnabled(created.id, false);
      var row = await (db.select(db.localReminders)..where((r) => r.id.equals(created.id))).getSingle();
      expect(row.isEnabled, isFalse);

      // Resume
      await repository.toggleReminderEnabled(created.id, true);
      row = await (db.select(db.localReminders)..where((r) => r.id.equals(created.id))).getSingle();
      expect(row.isEnabled, isTrue);
    });

    test('5. Complete reminder marks isCompleted and updates Drift', () async {
      final created = await repository.createReminder(
        title: 'Return Book',
        type: ReminderType.custom,
        scheduledAt: DateTime.now().add(const Duration(days: 1)),
      );

      await repository.markReminderCompleted(created.id, true);
      final row = await (db.select(db.localReminders)..where((r) => r.id.equals(created.id))).getSingle();
      expect(row.isCompleted, isTrue);

      // Completed reminders should not appear in upcoming
      final upcoming = await repository.getUpcomingReminders();
      expect(upcoming.any((r) => r.id == created.id), isFalse);
    });

    test('6. Delete reminder performs soft deletion with tombstone sync queue', () async {
      final created = await repository.createReminder(
        title: 'Cancel Subscription',
        type: ReminderType.custom,
        scheduledAt: DateTime.now().add(const Duration(days: 4)),
      );

      await repository.deleteReminder(created.id);

      // Should not be returned by getReminders
      final reminders = await repository.getReminders();
      expect(reminders.any((r) => r.id == created.id), isFalse);

      // Drift table has deletedAt populated
      final row = await (db.select(db.localReminders)..where((r) => r.id.equals(created.id))).getSingle();
      expect(row.deletedAt, isNotNull);

      // Outbox queue has delete action
      final deleteOps = await (db.select(db.localSyncQueue)
            ..where((q) => q.entityId.equals(created.id) & q.action.equals('delete')))
          .get();
      expect(deleteOps.isNotEmpty, isTrue);
    });

    test('7. Debt integration: auto-creates reminder and auto-cancels when settled', () async {
      const debtId = 'debt_abc_123';
      final dueDate = DateTime.now().add(const Duration(days: 7));
      final testDebt = Debt(
        id: debtId,
        personName: 'Abebe Bikila',
        amount: 2500.0,
        paidAmount: 0.0,
        type: DebtType.iOwe,
        dueDate: dueDate,
        isSettled: false,
      );

      // 1. Sync debt reminder on creation
      await repository.syncDebtReminder(testDebt);

      final reminders = await repository.getReminders();
      final debtReminder = reminders.firstWhere((r) => r.linkedEntityId == debtId);
      expect(debtReminder.title, 'Debt Payment Due: Abebe Bikila');
      expect(debtReminder.type, ReminderType.debt);
      expect(debtReminder.isEnabled, isTrue);

      // 2. Mark debt settled -> auto cancels reminder
      final settledDebt = Debt(
        id: debtId,
        personName: 'Abebe Bikila',
        amount: 2500.0,
        paidAmount: 2500.0,
        type: DebtType.iOwe,
        dueDate: dueDate,
        isSettled: true,
      );
      await repository.syncDebtReminder(settledDebt);

      final activeAfterSettled = await repository.getReminders();
      expect(activeAfterSettled.any((r) => r.linkedEntityId == debtId), isFalse);
    });
  });

  group('Phase 3 - NotificationService Quiet Hours Tests', () {
    final notificationService = NotificationService();

    test('Quiet hours disabled returns false for any time', () {
      notificationService.quietHoursEnabled = false;
      expect(notificationService.isInQuietHours(DateTime(2026, 11, 20, 23, 30)), isFalse);
      expect(notificationService.isInQuietHours(DateTime(2026, 11, 20, 3, 0)), isFalse);
      expect(notificationService.isInQuietHours(DateTime(2026, 11, 20, 14, 0)), isFalse);
    });

    test('Quiet hours overnight window (22:00 to 07:00) blocks during night and allows during day', () {
      notificationService.quietHoursEnabled = true;
      notificationService.quietHoursStartHour = 22;
      notificationService.quietHoursStartMinute = 0;
      notificationService.quietHoursEndHour = 7;
      notificationService.quietHoursEndMinute = 0;

      // Late evening (23:15) -> quiet
      expect(notificationService.isInQuietHours(DateTime(2026, 11, 20, 23, 15)), isTrue);

      // Midnight (00:00) -> quiet
      expect(notificationService.isInQuietHours(DateTime(2026, 11, 20, 0, 0)), isTrue);

      // Early morning (04:30) -> quiet
      expect(notificationService.isInQuietHours(DateTime(2026, 11, 20, 4, 30)), isTrue);

      // Just before window end (06:59) -> quiet
      expect(notificationService.isInQuietHours(DateTime(2026, 11, 20, 6, 59)), isTrue);

      // Morning after window (07:01) -> NOT quiet
      expect(notificationService.isInQuietHours(DateTime(2026, 11, 20, 7, 1)), isFalse);

      // Afternoon (14:00) -> NOT quiet
      expect(notificationService.isInQuietHours(DateTime(2026, 11, 20, 14, 0)), isFalse);
    });
  });
}
