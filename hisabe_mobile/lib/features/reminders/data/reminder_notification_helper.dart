import '../domain/models/reminder.dart';

/// Formats professional, informative notification titles and messages
/// for all HISABE reminder types. Prevents dry, repetitive or truncated messages.
class ReminderNotificationHelper {
  /// Formats a polished, professional notification title
  static String formatTitle(ReminderModel model) {
    final rawTitle = model.title.trim();
    final isTrivial = rawTitle.isEmpty ||
        rawTitle.toLowerCase() == 'ok' ||
        rawTitle.toLowerCase() == 'test' ||
        rawTitle.toLowerCase() == 'reminder' ||
        rawTitle.length < 3;

    switch (model.type) {
      case ReminderType.dailyExpense:
        return 'Daily Expense Check-in 📝';

      case ReminderType.bill:
        return isTrivial ? 'Bill Payment Due 💳' : 'Bill Due: $rawTitle 💳';

      case ReminderType.debt:
        return isTrivial ? 'Debt Due Today 🤝' : 'Debt Due: $rawTitle 🤝';

      case ReminderType.loan:
        return isTrivial ? 'Loan Collection Due 💰' : 'Loan Due: $rawTitle 💰';

      case ReminderType.income:
        return isTrivial ? 'Expected Income Alert 📈' : 'Income Expected: $rawTitle 📈';

      case ReminderType.custom:
        if (isTrivial) {
          return 'Financial Reminder 🔔';
        }
        return '$rawTitle 🔔';
    }
  }

  /// Formats an engaging, actionable notification message
  static String formatBody(ReminderModel model) {
    final hasCustomDesc = model.description != null &&
        model.description!.trim().isNotEmpty &&
        model.description!.trim().toLowerCase() != 'ok' &&
        model.description!.trim().length > 2;

    if (hasCustomDesc) {
      return model.description!.trim();
    }

    final rawTitle = model.title.trim();
    final isTrivial = rawTitle.isEmpty ||
        rawTitle.toLowerCase() == 'ok' ||
        rawTitle.toLowerCase() == 'test';

    switch (model.type) {
      case ReminderType.dailyExpense:
        return 'Take 30 seconds to record today\'s cash and bank expenses. Keep your balances accurate!';

      case ReminderType.bill:
        return isTrivial
            ? 'You have a scheduled bill payment due today. Open HISABE to record it.'
            : 'Your bill "$rawTitle" is due today. Open HISABE to mark it as paid.';

      case ReminderType.debt:
        return isTrivial
            ? 'You have a debt repayment due today. Stay on track with your commitments.'
            : 'Reminder: Debt repayment for "$rawTitle" is due today.';

      case ReminderType.loan:
        return isTrivial
            ? 'A loan collection is scheduled for today. Check your records in HISABE.'
            : 'Reminder: Loan collection from "$rawTitle" is scheduled for today.';

      case ReminderType.income:
        return isTrivial
            ? 'Expected income scheduled for today. Don\'t forget to record it once received!'
            : 'Expected income "$rawTitle" is due today. Tap to record it into your account.';

      case ReminderType.custom:
        return isTrivial
            ? 'Time for your scheduled financial check-in! Review your daily spending and goals.'
            : 'Scheduled reminder for "$rawTitle". Tap to check your accounts and stay on track.';
    }
  }
}
