import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  @visibleForTesting
  NotificationService.forTesting();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  // Notification Channel IDs
  static const String channelReminders = 'hisabe_reminders';
  static const String channelDaily = 'hisabe_daily_summary';
  static const String channelUrgent = 'hisabe_urgent';

  // Quiet hours settings (in-memory / configurable)
  bool quietHoursEnabled = false;
  int quietHoursStartHour = 22; // 10:00 PM
  int quietHoursStartMinute = 0;
  int quietHoursEndHour = 7; // 7:00 AM
  int quietHoursEndMinute = 0;

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // 1. Initialize Timezones (includes Ethiopian / East Africa time)
      tz.initializeTimeZones();
      _setupLocalTimezone();

      // 2. Android Initialization Settings
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // 3. Create Android Notification Channels
      if (Platform.isAndroid) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

        if (androidPlugin != null) {
          await _createChannels(androidPlugin);
        }
      }

      _isInitialized = true;
    } catch (e) {
      debugPrint('[NotificationService] Init error: $e');
    }
  }

  void _setupLocalTimezone() {
    try {
      // Set to East Africa / Addis Ababa (EAT, UTC+3) as authoritative default
      tz.setLocalLocation(tz.getLocation('Africa/Addis_Ababa'));
    } catch (_) {
      try {
        tz.setLocalLocation(tz.local);
      } catch (_) {}
    }
  }

  Future<void> _createChannels(
      AndroidFlutterLocalNotificationsPlugin androidPlugin) async {
    // Channel 1: High Priority Reminders (Bills, Debts, Loans)
    const channel1 = AndroidNotificationChannel(
      channelReminders,
      'HISABE Reminders',
      description: 'Scheduled reminders for bill payments, loans, and custom alerts',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    // Channel 2: Daily Expense Logs
    const channel2 = AndroidNotificationChannel(
      channelDaily,
      'HISABE Daily Expense Log',
      description: 'Daily reminder to log your daily expenses and income',
      importance: Importance.defaultImportance,
      playSound: true,
      enableVibration: true,
    );

    // Channel 3: Urgent Overdue Alerts
    const channel3 = AndroidNotificationChannel(
      channelUrgent,
      'HISABE Urgent Overdue Alerts',
      description: 'High-priority alerts for overdue loans and debt obligations',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    await androidPlugin.createNotificationChannel(channel1);
    await androidPlugin.createNotificationChannel(channel2);
    await androidPlugin.createNotificationChannel(channel3);
  }

  /// Request Android 13+ Notification Permissions and Exact Alarm Permissions
  Future<bool> requestPermissions() async {
    if (!Platform.isAndroid) return true;

    try {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      if (androidPlugin != null) {
        final granted = await androidPlugin.requestNotificationsPermission();
        final exactGranted = await androidPlugin.requestExactAlarmsPermission();
        return (granted ?? false) && (exactGranted ?? false);
      }
    } catch (e) {
      debugPrint('[NotificationService] Permission request error: $e');
    }
    return false;
  }

  /// Check if a given DateTime falls within active Quiet Hours
  bool isInQuietHours(DateTime dateTime) {
    if (!quietHoursEnabled) return false;

    final hour = dateTime.hour;
    final minute = dateTime.minute;
    final timeVal = hour * 60 + minute;
    final startVal = quietHoursStartHour * 60 + quietHoursStartMinute;
    final endVal = quietHoursEndHour * 60 + quietHoursEndMinute;

    if (startVal > endVal) {
      // Overnight quiet hours, e.g. 22:00 to 07:00
      return timeVal >= startVal || timeVal < endVal;
    } else {
      return timeVal >= startVal && timeVal < endVal;
    }
  }

  /// Schedule a one-time notification at a specific date and time
  Future<bool> scheduleOneTimeNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String channelId = channelReminders,
    bool sound = true,
    bool vibration = true,
    String? payload,
  }) async {
    try {
      await initialize();

      final now = DateTime.now();
      if (scheduledDate.isBefore(now)) {
        return false; // Cannot schedule in the past
      }

      // Check quiet hours: if in quiet hours, silence sound & vibration
      final inQuiet = isInQuietHours(scheduledDate);
      final effectiveSound = inQuiet ? false : sound;
      final effectiveVib = inQuiet ? false : vibration;

      final androidDetails = AndroidNotificationDetails(
        channelId,
        channelId == channelDaily ? 'HISABE Daily Expense Log' : 'HISABE Reminders',
        importance: Importance.high,
        priority: Priority.high,
        playSound: effectiveSound,
        enableVibration: effectiveVib,
        subText: 'HISABE',
        groupKey: 'com.hisabe.reminders',
        styleInformation: BigTextStyleInformation(
          body,
          contentTitle: title,
          summaryText: 'HISABE',
        ),
      );

      final details = NotificationDetails(android: androidDetails);
      final tzDateTime = tz.TZDateTime.from(scheduledDate, tz.local);

      // Cancel any existing alarm with this ID to prevent duplicate stacked triggers
      await cancelNotification(id);

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzDateTime,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );

      return true;
    } catch (e) {
      debugPrint('[NotificationService] Schedule error: $e');
      return false;
    }
  }

  /// Schedule recurring daily notification at a specific time of day (e.g. 20:00)
  Future<bool> scheduleDailyNotification({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    String channelId = channelDaily,
    bool sound = true,
    bool vibration = true,
    String? payload,
  }) async {
    try {
      await initialize();

      final now = tz.TZDateTime.now(tz.local);
      var scheduledDate = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );

      // If scheduled time has already passed today, schedule for tomorrow
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      final inQuiet = isInQuietHours(scheduledDate);
      final androidDetails = AndroidNotificationDetails(
        channelId,
        'HISABE Daily Expense Log',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: inQuiet ? false : sound,
        enableVibration: inQuiet ? false : vibration,
        subText: 'HISABE',
        groupKey: 'com.hisabe.reminders',
        styleInformation: BigTextStyleInformation(
          body,
          contentTitle: title,
          summaryText: 'HISABE',
        ),
      );

      // Cancel any existing alarm with this ID to prevent duplicate stacked triggers
      await cancelNotification(id);

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: NotificationDetails(android: androidDetails),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payload,
      );

      return true;
    } catch (e) {
      debugPrint('[NotificationService] Daily schedule error: $e');
      return false;
    }
  }

  /// Schedule recurring weekly notification at a specific day and time
  Future<bool> scheduleWeeklyNotification({
    required int id,
    required String title,
    required String body,
    required DateTime targetDate,
    String channelId = channelReminders,
    bool sound = true,
    bool vibration = true,
    String? payload,
  }) async {
    try {
      await initialize();

      final now = tz.TZDateTime.now(tz.local);
      var scheduledDate = tz.TZDateTime.from(targetDate, tz.local);

      while (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 7));
      }

      final inQuiet = isInQuietHours(scheduledDate);
      final androidDetails = AndroidNotificationDetails(
        channelId,
        'HISABE Reminders',
        importance: Importance.high,
        priority: Priority.high,
        playSound: inQuiet ? false : sound,
        enableVibration: inQuiet ? false : vibration,
        subText: 'HISABE',
        groupKey: 'com.hisabe.reminders',
        styleInformation: BigTextStyleInformation(
          body,
          contentTitle: title,
          summaryText: 'HISABE',
        ),
      );

      // Cancel any existing alarm with this ID to prevent duplicate stacked triggers
      await cancelNotification(id);

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: NotificationDetails(android: androidDetails),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: payload,
      );

      return true;
    } catch (e) {
      debugPrint('[NotificationService] Weekly schedule error: $e');
      return false;
    }
  }

  /// Schedule recurring monthly notification at a specific day of month and time
  Future<bool> scheduleMonthlyNotification({
    required int id,
    required String title,
    required String body,
    required DateTime targetDate,
    String channelId = channelReminders,
    bool sound = true,
    bool vibration = true,
    String? payload,
  }) async {
    try {
      await initialize();

      final now = tz.TZDateTime.now(tz.local);
      var scheduledDate = tz.TZDateTime.from(targetDate, tz.local);

      while (scheduledDate.isBefore(now)) {
        // Increment month
        scheduledDate = tz.TZDateTime(
          tz.local,
          scheduledDate.month == 12 ? scheduledDate.year + 1 : scheduledDate.year,
          scheduledDate.month == 12 ? 1 : scheduledDate.month + 1,
          scheduledDate.day,
          scheduledDate.hour,
          scheduledDate.minute,
        );
      }

      final inQuiet = isInQuietHours(scheduledDate);
      final androidDetails = AndroidNotificationDetails(
        channelId,
        'HISABE Reminders',
        importance: Importance.high,
        priority: Priority.high,
        playSound: inQuiet ? false : sound,
        enableVibration: inQuiet ? false : vibration,
        subText: 'HISABE',
        groupKey: 'com.hisabe.reminders',
        styleInformation: BigTextStyleInformation(
          body,
          contentTitle: title,
          summaryText: 'HISABE',
        ),
      );

      // Cancel any existing alarm with this ID to prevent duplicate stacked triggers
      await cancelNotification(id);

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: NotificationDetails(android: androidDetails),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime,
        payload: payload,
      );

      return true;
    } catch (e) {
      debugPrint('[NotificationService] Monthly schedule error: $e');
      return false;
    }
  }

  /// Show an instant local notification for testing or immediate confirmation
  Future<void> showInstantNotification({
    required int id,
    required String title,
    required String body,
    String channelId = channelReminders,
    String? payload,
  }) async {
    await initialize();
    await requestPermissions();

    final androidDetails = AndroidNotificationDetails(
      channelId,
      'HISABE Reminders',
      channelDescription: 'Scheduled reminders for bill payments, loans, and custom alerts',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      channelShowBadge: true,
      subText: 'HISABE',
      groupKey: 'com.hisabe.reminders',
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
        summaryText: 'HISABE',
      ),
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: androidDetails),
      payload: payload,
    );
  }

  /// Cancel a specific scheduled notification by ID
  Future<void> cancelNotification(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('[NotificationService] Cancel error: $e');
    }
  }

  /// Cancel all scheduled notifications
  Future<void> cancelAllNotifications() async {
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('[NotificationService] Cancel all error: $e');
    }
  }

  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('[NotificationService] Notification tapped: ${response.payload}');
  }
}
