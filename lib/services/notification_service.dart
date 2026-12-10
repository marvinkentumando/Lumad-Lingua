import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _prefDailyReminderEnabled = 'lumad_pref_reminder_enabled';
const String _prefDailyReminderHour = 'lumad_pref_reminder_hour';
const String _prefDailyReminderMinute = 'lumad_pref_reminder_minute';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isDailyReminderEnabled = true;
  int _reminderHour = 20; // 8:00 PM default
  int _reminderMinute = 0;
  bool _isInitialized = false;

  bool get isDailyReminderEnabled => _isDailyReminderEnabled;
  int get reminderHour => _reminderHour;
  int get reminderMinute => _reminderMinute;

  static const List<Map<String, String>> _reminderMessages = [
    {
      'title': 'Madyaw na allaw!',
      'body': 'Time for your daily Mansaka language practice! Keep your streak alive!',
    },
    {
      'title': 'Lumad Lingua Practice Time',
      'body': 'Spend 2 minutes today to master new indigenous vocabulary!',
    },
    {
      'title': 'Keep Your Streak Active!',
      'body': 'Log in now and complete your daily flashcards and drills!',
    },
    {
      'title': 'Preserve Cultural Heritage',
      'body': 'Discover new indigenous words and strengthen your Mansaka fluency today!',
    },
  ];

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isDailyReminderEnabled =
          prefs.getBool(_prefDailyReminderEnabled) ?? true;
      _reminderHour = prefs.getInt(_prefDailyReminderHour) ?? 20;
      _reminderMinute = prefs.getInt(_prefDailyReminderMinute) ?? 0;

      const initializationSettingsAndroid = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const initializationSettingsDarwin = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initializationSettings = InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsDarwin,
      );

      await _notificationsPlugin.initialize(initializationSettings);
      _isInitialized = true;

      if (_isDailyReminderEnabled) {
        await scheduleDailyReminder(
          hour: _reminderHour,
          minute: _reminderMinute,
          showConfirmation: false,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          'NotificationService native initialization error/fallback: $e',
        );
      }
    }
  }

  Future<void> setDailyReminderEnabled(bool enabled) async {
    _isDailyReminderEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefDailyReminderEnabled, enabled);
    } catch (_) {}

    if (enabled) {
      await scheduleDailyReminder(
        hour: _reminderHour,
        minute: _reminderMinute,
        showConfirmation: true,
      );
    } else {
      await cancelDailyReminder();
    }
  }

  Future<void> setDailyReminderTime(int hour, int minute) async {
    _reminderHour = hour;
    _reminderMinute = minute;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefDailyReminderHour, hour);
      await prefs.setInt(_prefDailyReminderMinute, minute);
    } catch (_) {}

    if (_isDailyReminderEnabled) {
      await scheduleDailyReminder(
        hour: hour,
        minute: minute,
        showConfirmation: true,
      );
    }
  }

  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
    bool showConfirmation = false,
  }) async {
    _reminderHour = hour;
    _reminderMinute = minute;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefDailyReminderHour, hour);
      await prefs.setInt(_prefDailyReminderMinute, minute);
    } catch (_) {}

    if (!_isInitialized) {
      await initialize();
    }

    try {
      await _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();

      const androidDetails = AndroidNotificationDetails(
        'lumad_reminders_channel',
        'Daily Practice Reminders',
        channelDescription:
            'Channel for Lumad Lingua daily streak study reminders',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      final msg = _reminderMessages[Random().nextInt(_reminderMessages.length)];

      try {
        await _notificationsPlugin.periodicallyShow(
          101,
          msg['title']!,
          msg['body']!,
          RepeatInterval.daily,
          notificationDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      } catch (_) {
        await _notificationsPlugin.periodicallyShow(
          101,
          msg['title']!,
          msg['body']!,
          RepeatInterval.daily,
          notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }

      if (showConfirmation) {
        final period = hour >= 12 ? 'PM' : 'AM';
        final h = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
        final m = minute.toString().padLeft(2, '0');
        final timeStr = '$h:$m $period';

        await _notificationsPlugin.show(
          102,
          'Reminder Active!',
          'Daily practice reminder set for $timeStr. Maintain your streak and preserve Lumad heritage today!',
          notificationDetails,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Native OS notification schedule fallback: $e');
      }
    }
  }

  Future<void> cancelDailyReminder() async {
    try {
      await _notificationsPlugin.cancel(101);
      await _notificationsPlugin.cancel(102);
    } catch (_) {}
    if (kDebugMode) {
      debugPrint('Daily practice reminder cancelled.');
    }
  }
}
