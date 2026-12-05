import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:convert';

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
  }) async {
    final newNotif = AppNotification(
      id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      message: message,
      timestamp: DateTime.now(),
      type: type,
    );
    final updated = [newNotif, ...state];
    state = updated;
    await _saveNotifications(updated);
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
