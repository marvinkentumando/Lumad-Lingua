import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../utils/constants.dart';
import '../../utils/app_localizations.dart';
import '../../models/notification_item_model.dart';
import '../../providers/localization_provider.dart';
import '../../providers/notification_history_provider.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/lumad_detail_navbar.dart';
import '../../services/notification_service.dart';

class NotificationScreen extends ConsumerStatefulWidget {
  const NotificationScreen({super.key});

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen> {
  String _selectedFilter =
      'all'; // 'all', 'unread', 'streak', 'reward', 'duel', 'system', 'reminder'

  IconData _getIconForType(String type) {
    switch (type) {
      case 'streak':
        return Icons.local_fire_department;
      case 'reward':
        return Icons.emoji_events;
      case 'duel':
        return Icons.sports_esports;
      case 'system':
        return Icons.info_outline;
      case 'reminder':
      default:
        return Icons.notifications_active;
    }
  }

  Color _getColorForType(String type) {
    switch (type) {
      case 'streak':
        return AppColors.semanticRed;
      case 'reward':
        return AppColors.gold500;
      case 'duel':
        return Colors.orangeAccent;
      case 'system':
        return AppColors.gold400;
      case 'reminder':
      default:
        return AppColors.gold500;
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes <= 0 ? 1 : diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isYesterday(DateTime date) {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return _isSameDay(date, yesterday);
  }

  String _getActionLabel(String type, String langCode) {
    switch (type) {
      case 'streak':
      case 'reminder':
        return RegionalStrings.get(langCode, 'actionPracticeNow');
      case 'reward':
        return RegionalStrings.get(langCode, 'actionViewBadge');
      case 'duel':
        return RegionalStrings.get(langCode, 'actionOpenDuel');
      case 'system':
        return RegionalStrings.get(langCode, 'actionViewClassroom');
      default:
        return RegionalStrings.get(langCode, 'actionView');
    }
  }

  void _handleNotificationTap(AppNotification notif) {
    HapticFeedback.selectionClick();
    ref.read(notificationHistoryProvider.notifier).markAsRead(notif.id);
    if (notif.route != null && notif.route!.isNotEmpty) {
      context.push(notif.route!);
    }
  }

  void _showNotificationSettings(BuildContext context, String langCode) {
    final notificationService = NotificationService();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            bool isEnabled = notificationService.isDailyReminderEnabled;
            int hour = notificationService.reminderHour;
            int minute = notificationService.reminderMinute;

            final period = hour >= 12 ? 'PM' : 'AM';
            final h = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
            final m = minute.toString().padLeft(2, '0');
            final timeDisplay = '$h:$m $period';

            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.settings_suggest_rounded,
                        color: AppColors.gold500,
                        size: 26,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        RegionalStrings.get(langCode, 'notificationSettings'),
                        style: AppTypography.h3.copyWith(
                          color: AppColors.textColor(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      RegionalStrings.get(langCode, 'dailyReminderEnabled'),
                      style: AppTypography.bodyLarge.copyWith(
                        color: AppColors.textColor(context),
                      ),
                    ),
                    value: isEnabled,
                    activeThumbColor: AppColors.gold500,
                    onChanged: (val) async {
                      await notificationService.setDailyReminderEnabled(val);
                      setModalState(() {});
                      setState(() {});
                    },
                  ),
                  if (isEnabled) ...[
                    const Divider(color: AppColors.creamBorder, height: 24),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.access_time_rounded,
                        color: AppColors.gold500,
                      ),
                      title: Text(
                        RegionalStrings.get(langCode, 'notificationTime'),
                        style: AppTypography.body.copyWith(
                          color: AppColors.textColor(context),
                        ),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold500.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(AppRadius.chip),
                          border: Border.all(color: AppColors.gold500),
                        ),
                        child: Text(
                          timeDisplay,
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.gold500,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay(hour: hour, minute: minute),
                        );
                        if (picked != null) {
                          await notificationService.setDailyReminderTime(
                            picked.hour,
                            picked.minute,
                          );
                          setModalState(() {});
                          setState(() {});
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  BrandButton(
                    text: RegionalStrings.get(langCode, 'close'),
                    type: BrandButtonType.primary,
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final langCode = ref.watch(localizationProvider);
    final notifications = ref.watch(notificationHistoryProvider);

    final filteredNotifications = notifications.where((n) {
      if (_selectedFilter == 'unread') return !n.isRead;
      if (_selectedFilter != 'all') return n.type == _selectedFilter;
      return true;
    }).toList();

    final now = DateTime.now();
    final todayList = filteredNotifications
        .where((n) => _isSameDay(n.timestamp, now))
        .toList();
    final yesterdayList = filteredNotifications
        .where((n) => _isYesterday(n.timestamp))
        .toList();
    final earlierList = filteredNotifications
        .where(
          (n) => !_isSameDay(n.timestamp, now) && !_isYesterday(n.timestamp),
        )
        .toList();

    return Scaffold(
      appBar: LumadDetailNavbar(
        title: RegionalStrings.get(langCode, 'notificationsTitle'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Colors.white70),
            tooltip: RegionalStrings.get(langCode, 'notificationSettings'),
            onPressed: () {
              HapticFeedback.lightImpact();
              _showNotificationSettings(context, langCode);
            },
          ),
          if (notifications.isNotEmpty) ...[
            IconButton(
              icon: const Icon(Icons.done_all, color: AppColors.gold500),
              tooltip: RegionalStrings.get(langCode, 'markAllAsRead'),
              onPressed: () {
                HapticFeedback.lightImpact();
                ref.read(notificationHistoryProvider.notifier).markAllAsRead();
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.white70),
              tooltip: RegionalStrings.get(langCode, 'clearNotifications'),
              onPressed: () async {
                HapticFeedback.mediumImpact();
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: AppColors.cardColor(context),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.modal),
                    ),
                    title: Row(
                      children: [
                        const Icon(
                          Icons.delete_sweep_rounded,
                          color: AppColors.semanticRed,
                          size: 26,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            RegionalStrings.get(
                              langCode,
                              'clearAllNotificationsTitle',
                            ),
                            style: AppTypography.h3.copyWith(
                              color: AppColors.textColor(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                    content: Text(
                      RegionalStrings.get(
                        langCode,
                        'clearAllNotificationsMessage',
                      ),
                      style: AppTypography.body.copyWith(
                        color: AppColors.textColor(context),
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: Text(
                          RegionalStrings.get(langCode, 'cancel'),
                          style: AppTypography.body.copyWith(
                            color: AppColors.subtitleColor(context),
                          ),
                        ),
                      ),
                      BrandButton(
                        text: RegionalStrings.get(langCode, 'clearAll'),
                        type: BrandButtonType.primary,
                        onPressed: () => Navigator.of(ctx).pop(true),
                      ),
                    ],
                  ),
                );

                if (confirm == true && context.mounted) {
                  ref.read(notificationHistoryProvider.notifier).clearAll();
                }
              },
            ),
          ],
        ],
      ),
      body: LumadBackground(
        child: Column(
          children: [
            if (notifications.isNotEmpty)
              Container(
                height: 56,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  children: [
                    _buildFilterChip(
                      'all',
                      RegionalStrings.get(langCode, 'filterAll'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      'unread',
                      RegionalStrings.get(langCode, 'filterUnread'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      'streak',
                      RegionalStrings.get(langCode, 'filterStreak'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      'reward',
                      RegionalStrings.get(langCode, 'filterReward'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      'duel',
                      RegionalStrings.get(langCode, 'filterDuel'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      'system',
                      RegionalStrings.get(langCode, 'filterSystem'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      'reminder',
                      RegionalStrings.get(langCode, 'filterReminder'),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.gold500,
                backgroundColor: AppColors.forest800,
                onRefresh: () async {
                  HapticFeedback.selectionClick();
                  await Future.delayed(const Duration(milliseconds: 500));
                },
                child: filteredNotifications.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: MediaQuery.of(context).size.height * 0.65,
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.lg,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.gold500.withValues(
                                        alpha: 0.1,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.notifications_active_outlined,
                                      size: 56,
                                      color: AppColors.gold500,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  Text(
                                    RegionalStrings.get(
                                      langCode,
                                      'noNotifications',
                                    ),
                                    style: AppTypography.h3.copyWith(
                                      color: AppColors.textColor(context),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    RegionalStrings.get(
                                      langCode,
                                      'noNotificationsDesc',
                                    ),
                                    textAlign: TextAlign.center,
                                    style: AppTypography.body.copyWith(
                                      color: AppColors.subtitleColor(context),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  SizedBox(
                                    width: 200,
                                    child: BrandButton(
                                      text: RegionalStrings.get(
                                        langCode,
                                        'startLearningCta',
                                      ),
                                      type: BrandButtonType.primary,
                                      onPressed: () {
                                        HapticFeedback.lightImpact();
                                        context.push('/learn');
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                    : ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(AppSpacing.md),
                        children: [
                          if (todayList.isNotEmpty) ...[
                            _buildSectionHeader(
                              RegionalStrings.get(langCode, 'headerToday'),
                            ),
                            ...todayList.map(
                              (notif) => _buildNotificationCard(notif, langCode),
                            ),
                          ],
                          if (yesterdayList.isNotEmpty) ...[
                            _buildSectionHeader(
                              RegionalStrings.get(langCode, 'headerYesterday'),
                            ),
                            ...yesterdayList.map(
                              (notif) => _buildNotificationCard(notif, langCode),
                            ),
                          ],
                          if (earlierList.isNotEmpty) ...[
                            _buildSectionHeader(
                              RegionalStrings.get(langCode, 'headerEarlier'),
                            ),
                            ...earlierList.map(
                              (notif) => _buildNotificationCard(notif, langCode),
                            ),
                          ],
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.xs,
        top: AppSpacing.sm,
        bottom: AppSpacing.xs,
      ),
      child: Text(
        title.toUpperCase(),
        style: AppTypography.caption.copyWith(
          color: AppColors.gold500,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildNotificationCard(AppNotification notif, String langCode) {
    final iconColor = _getColorForType(notif.type);

    return Dismissible(
      key: Key(notif.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.semanticRed,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (direction) {
        final deletedNotif = notif;
        ref
            .read(notificationHistoryProvider.notifier)
            .deleteNotification(notif.id);
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Notification removed'),
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Undo',
              textColor: AppColors.gold500,
              onPressed: () {
                ref
                    .read(notificationHistoryProvider.notifier)
                    .addNotification(
                      title: deletedNotif.title,
                      message: deletedNotif.message,
                      type: deletedNotif.type,
                      route: deletedNotif.route,
                    );
              },
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: BrandCard(
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.card),
            onTap: () => _handleNotificationTap(notif),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _getIconForType(notif.type),
                    color: iconColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              notif.title,
                              style: AppTypography.bodyLarge.copyWith(
                                color: Colors.white,
                                fontWeight:
                                    notif.isRead
                                        ? FontWeight.normal
                                        : FontWeight.bold,
                              ),
                            ),
                          ),
                          if (!notif.isRead)
                            Container(
                              width: 10,
                              height: 10,
                              margin: const EdgeInsets.only(left: 6),
                              decoration: const BoxDecoration(
                                color: AppColors.gold500,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        notif.message,
                        style: AppTypography.body.copyWith(
                          color: AppColors.creamBorder,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (notif.route != null && notif.route!.isNotEmpty)
                            InkWell(
                              onTap: () => _handleNotificationTap(notif),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.gold500.withValues(
                                    alpha: 0.15,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.chip,
                                  ),
                                  border: Border.all(
                                    color: AppColors.gold500.withValues(
                                      alpha: 0.5,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _getActionLabel(notif.type, langCode),
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.gold500,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 10,
                                      color: AppColors.gold500,
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            const SizedBox.shrink(),
                          Text(
                            _formatTimestamp(notif.timestamp),
                            style: AppTypography.caption.copyWith(
                              color: AppColors.creamText3,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.gold500,
      backgroundColor: AppColors.forest800,
      labelStyle: TextStyle(
        color: isSelected ? Colors.black : Colors.white,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (selected) {
        if (selected) {
          HapticFeedback.selectionClick();
          setState(() {
            _selectedFilter = value;
          });
        }
      },
    );
  }
}
