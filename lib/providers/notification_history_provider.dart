import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/notification_item_model.dart';

class NotificationHistoryNotifier extends Notifier<List<AppNotification>> {
  static const String _prefKey = 'lumad_notification_history';

  @override
  List<AppNotification> build() {
    _loadNotifications();
    return [
      AppNotification(
        id: 'welcome_notif',
        title: 'Welcome to Lumad Lingua!',
        message: 'Keep up your daily Mansaka practice to maintain your learning streak.',
        timestamp: DateTime.now().subtract(const Duration(hours: 2)),
        type: 'system',
        route: '/learn',
      ),
    ];
  }

  Future<void> _loadNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_prefKey);
      if (jsonString != null) {
        final List<dynamic> decoded = jsonDecode(jsonString);
        final list = decoded
            .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
            .toList();
        if (list.isNotEmpty) {
          state = list;
        }
      }
    } catch (_) {}
  }

  Future<void> _saveNotifications(List<AppNotification> notifications) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = jsonEncode(
        notifications.map((e) => e.toJson()).toList(),
      );
      await prefs.setString(_prefKey, jsonString);
    } catch (_) {}
  }

  Future<void> addNotification({
    required String title,
    required String message,
    String type = 'reminder',
    String? route,
  }) async {
    // Avoid duplicate identical notifications within the last 1 minute
    final now = DateTime.now();
    final isDuplicate = state.any(
      (n) =>
          n.title == title &&
          n.message == message &&
          now.difference(n.timestamp).inMinutes < 1,
    );
    if (isDuplicate) return;

    final newNotif = AppNotification(
      id: 'notif_${now.millisecondsSinceEpoch}',
      title: title,
      message: message,
      timestamp: now,
      type: type,
      route: route,
    );
    final updated = [newNotif, ...state];
    state = updated;
    await _saveNotifications(updated);
  }

  Future<void> addStreakNotification({
    required String title,
    required String message,
  }) async {
    await addNotification(
      title: title,
      message: message,
      type: 'streak',
      route: '/streak',
    );
  }

  Future<void> addRewardNotification({
    required String title,
    required String message,
  }) async {
    await addNotification(
      title: title,
      message: message,
      type: 'reward',
      route: '/achievements',
    );
  }

  Future<void> addDuelNotification({
    required String title,
    required String message,
  }) async {
    await addNotification(
      title: title,
      message: message,
      type: 'duel',
      route: '/arena',
    );
  }

  Future<void> addSystemNotification({
    required String title,
    required String message,
    String? route,
  }) async {
    await addNotification(
      title: title,
      message: message,
      type: 'system',
      route: route,
    );
  }

  Future<void> markAsRead(String id) async {
    final updated = state
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList();
    state = updated;
    await _saveNotifications(updated);
  }

  Future<void> deleteNotification(String id) async {
    final updated = state.where((n) => n.id != id).toList();
    state = updated;
    await _saveNotifications(updated);
  }

  Future<void> markAllAsRead() async {
    final updated = state.map((n) => n.copyWith(isRead: true)).toList();
    state = updated;
    await _saveNotifications(updated);
  }

  Future<void> clearAll() async {
    state = [];
    await _saveNotifications([]);
  }
}

final notificationHistoryProvider =
    NotifierProvider<NotificationHistoryNotifier, List<AppNotification>>(() {
      return NotificationHistoryNotifier();
    });
