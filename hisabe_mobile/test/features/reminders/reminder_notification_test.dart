import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/features/reminders/data/reminder_notification_helper.dart';
import 'package:hisabe_mobile/features/reminders/domain/models/reminder.dart';

void main() {
  group('ReminderNotificationHelper Tests', () {
    test('Daily Expense Reminder formats clear title and engaging actionable body', () {
      final model = ReminderModel(
        id: '1',
        userId: 'u1',
        title: 'Daily Expense Log',
        type: ReminderType.dailyExpense,
        scheduledAt: DateTime.now(),
        repeatFrequency: RepeatFrequency.daily,
        timeOfDay: '20:00',
        notificationId: 101,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final title = ReminderNotificationHelper.formatTitle(model);
      final body = ReminderNotificationHelper.formatBody(model);

      expect(title, equals('Daily Expense Check-in 📝'));
      expect(body, contains('Take 30 seconds to record today\'s'));
      expect(body, isNot(equals('Time to log your daily financial activity')));
    });

    test('Trivial title like "ok" is formatted gracefully into a proper title', () {
      final model = ReminderModel(
        id: '2',
        userId: 'u1',
        title: 'ok',
        type: ReminderType.custom,
        scheduledAt: DateTime.now(),
        repeatFrequency: RepeatFrequency.none,
        notificationId: 102,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final title = ReminderNotificationHelper.formatTitle(model);
      final body = ReminderNotificationHelper.formatBody(model);

      expect(title, equals('Financial Reminder 🔔'));
      expect(title, isNot(equals('ok')));
      expect(body, contains('scheduled financial check-in'));
    });

    test('Meaningful custom reminder retains user title with clean icon and body', () {
      final model = ReminderModel(
        id: '3',
        userId: 'u1',
        title: 'Review Monthly Rent',
        description: 'Check bank transfer confirmation receipt',
        type: ReminderType.custom,
        scheduledAt: DateTime.now(),
        repeatFrequency: RepeatFrequency.monthly,
        notificationId: 103,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final title = ReminderNotificationHelper.formatTitle(model);
      final body = ReminderNotificationHelper.formatBody(model);

      expect(title, equals('Review Monthly Rent 🔔'));
      expect(body, equals('Check bank transfer confirmation receipt'));
    });

    test('Bill and Debt reminders generate specific actionable messages', () {
      final bill = ReminderModel(
        id: '4',
        userId: 'u1',
        title: 'Water Bill',
        type: ReminderType.bill,
        scheduledAt: DateTime.now(),
        repeatFrequency: RepeatFrequency.monthly,
        notificationId: 104,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      expect(ReminderNotificationHelper.formatTitle(bill), equals('Bill Due: Water Bill 💳'));
      expect(ReminderNotificationHelper.formatBody(bill), contains('Your bill "Water Bill" is due today'));

      final debt = ReminderModel(
        id: '5',
        userId: 'u1',
        title: 'Abebe Bikila',
        type: ReminderType.debt,
        scheduledAt: DateTime.now(),
        repeatFrequency: RepeatFrequency.none,
        notificationId: 105,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      expect(ReminderNotificationHelper.formatTitle(debt), equals('Debt Due: Abebe Bikila 🤝'));
      expect(ReminderNotificationHelper.formatBody(debt), contains('Debt repayment for "Abebe Bikila" is due today'));
    });
  });
}
