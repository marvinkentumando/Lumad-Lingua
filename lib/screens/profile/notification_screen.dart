import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../utils/constants.dart';
import '../../utils/app_localizations.dart';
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
      'all'; // 'all', 'unread', 'streak', 'reward', 'system', 'reminder'

  IconData _getIconForType(String type) {
    switch (type) {
      case 'streak':
        return Icons.local_fire_department;
      case 'reward':
        return Icons.emoji_events;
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
      case 'system':
        return AppColors.forest500;
      case 'reminder':
      default:
        return AppColors.forest700;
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

            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    RegionalStrings.get(langCode, 'notificationSettings'),
                    style: AppTypography.h3.copyWith(
                      color: AppColors.textColor(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SwitchListTile(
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
                        Text(
                          RegionalStrings.get(
                            langCode,
                            'clearAllNotificationsTitle',
                          ),
                          style: AppTypography.h3.copyWith(
                            color: AppColors.textColor(context),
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
                            height: MediaQuery.of(context).size.height * 0.6,
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.notifications_off_outlined,
                                    size: 64,
                                    color: AppColors.creamBorder,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  Text(
                                    RegionalStrings.get(
                                      langCode,
                                      'noNotifications',
                                    ),
                                    style: AppTypography.h3.copyWith(
                                      color: AppColors.subtitleColor(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(AppSpacing.md),
                        itemCount: filteredNotifications.length,
                        itemBuilder: (context, index) {
                          final notif = filteredNotifications[index];
                          final iconColor = _getColorForType(notif.type);

                          return Dismissible(
                            key: Key(notif.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              margin: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.semanticRed,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.card,
                                ),
                              ),
                              child: const Icon(
                                Icons.delete,
                                color: Colors.white,
                              ),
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
                                          .read(
                                            notificationHistoryProvider
                                                .notifier,
                                          )
                                          .addNotification(
                                            title: deletedNotif.title,
                                            message: deletedNotif.message,
                                            type: deletedNotif.type,
                                          );
                                    },
                                  ),
                                ),
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: BrandCard(
                                child: InkWell(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    ref
                                        .read(
                                          notificationHistoryProvider.notifier,
                                        )
                                        .markAsRead(notif.id);
                                  },
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(
                                          AppSpacing.sm,
                                        ),
                                        decoration: BoxDecoration(
                                          color: iconColor.withValues(
                                            alpha: 0.2,
                                          ),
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
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    notif.title,
                                                    style: AppTypography
                                                        .bodyLarge
                                                        .copyWith(
                                                          color: Colors.white,
                                                          fontWeight:
                                                              notif.isRead
                                                              ? FontWeight
                                                                    .normal
                                                              : FontWeight.bold,
                                                        ),
                                                  ),
                                                ),
                                                if (!notif.isRead)
                                                  Container(
                                                    width: 10,
                                                    height: 10,
                                                    decoration:
                                                        const BoxDecoration(
                                                          color:
                                                              AppColors.gold500,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.xs,
                                            ),
                                            Text(
                                              notif.message,
                                              style: AppTypography.body
                                                  .copyWith(
                                                    color:
                                                        AppColors.creamBorder,
                                                    fontSize: 14,
                                                  ),
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.xs,
                                            ),
                                            Align(
                                              alignment: Alignment.centerRight,
                                              child: Text(
                                                _formatTimestamp(
                                                  notif.timestamp,
                                                ),
                                                style: AppTypography.caption
                                                    .copyWith(
                                                      color:
                                                          AppColors.creamText3,
                                                    ),
                                              ),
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
                        },
                      ),
              ),
            ),
          ],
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
