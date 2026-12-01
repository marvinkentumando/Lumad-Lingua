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

class NotificationScreen extends ConsumerWidget {
  const NotificationScreen({super.key});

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final langCode = ref.watch(localizationProvider);
    final notifications = ref.watch(notificationHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(RegionalStrings.get(langCode, 'notificationsTitle'), style: AppTypography.h2.copyWith(color: Colors.white)),
        backgroundColor: AppColors.forest700,
        elevation: 0,
        actions: [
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
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.modal)),
                    title: Row(
                      children: [
                        const Icon(Icons.delete_sweep_rounded, color: AppColors.semanticRed, size: 26),
                        const SizedBox(width: 8),
                        Text('Clear All Notifications?', style: AppTypography.h3.copyWith(color: AppColors.textColor(context))),
                      ],
                    ),
                    content: Text(
                      'Are you sure you want to delete all notification history? This action cannot be undone.',
                      style: AppTypography.body.copyWith(color: AppColors.textColor(context)),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: Text('Cancel', style: AppTypography.body.copyWith(color: AppColors.subtitleColor(context))),
                      ),
                      BrandButton(
                        text: 'Clear All',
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
        child: RefreshIndicator(
          color: AppColors.gold500,
          backgroundColor: AppColors.forest800,
          onRefresh: () async {
            HapticFeedback.selectionClick();
            await Future.delayed(const Duration(milliseconds: 500));
          },
          child: notifications.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.7,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.notifications_off_outlined, size: 64, color: AppColors.creamBorder),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              RegionalStrings.get(langCode, 'noNotifications'),
                              style: AppTypography.h3.copyWith(color: AppColors.subtitleColor(context)),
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
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    final notif = notifications[index];
                    final iconColor = _getColorForType(notif.type);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: BrandCard(
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            ref.read(notificationHistoryProvider.notifier).markAsRead(notif.id);
                          },
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                decoration: BoxDecoration(
                                  color: iconColor.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(_getIconForType(notif.type), color: iconColor, size: 24),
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
                                              fontWeight: notif.isRead ? FontWeight.normal : FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        if (!notif.isRead)
                                          Container(
                                            width: 10,
                                            height: 10,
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
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        _formatTimestamp(notif.timestamp),
                                        style: AppTypography.caption.copyWith(color: AppColors.creamText3),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
