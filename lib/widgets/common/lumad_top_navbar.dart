import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../utils/constants.dart';
import '../../utils/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/localization_provider.dart';
import '../../providers/notification_history_provider.dart';
import '../../providers/hearts_provider.dart';
import '../../models/notification_item_model.dart';
import 'lumad_logo_emblem.dart';
import 'heart_refill_modal.dart';
import '../gamification/streak_indicator.dart';
import '../../screens/gamification/streak_dashboard_screen.dart';

ImageProvider? getAvatarImage(String? url) {
  if (url == null || url.isEmpty) return null;
  if (url.startsWith('http://') || url.startsWith('https://')) {
    return NetworkImage(url);
  }
  if (url.startsWith('assets/')) return AssetImage(url);
  return FileImage(File(url));
}

class LumadTopNavbar extends ConsumerWidget implements PreferredSizeWidget {
  final String? title;
  final bool showGreeting;

  const LumadTopNavbar({super.key, this.title, this.showGreeting = false});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final isCustomActive = ref.watch(customThemeAccentProvider);
    final langCode = ref.watch(localizationProvider);
    final notifications = ref.watch(notificationHistoryProvider);
    final heartsAsync = ref.watch(heartsProvider);
    final heartsCount = heartsAsync.value ?? 5;
    final unreadCount = notifications
        .where((AppNotification n) => !n.isRead)
        .length;
    final navbarBg = isCustomActive
        ? const Color(0xFF5C0E1E)
        : AppColors.forest800;
    final hasFrame = user?.equippedFrame != null;

    return AppBar(
      backgroundColor: navbarBg,
      elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: AppSpacing.sm,
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const LumadLogoEmblem(size: 34, borderRadius: 10),
          const SizedBox(width: 4),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              physics: const BouncingScrollPhysics(),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (user != null && user.isXpBoosterActive) ...[
                    GestureDetector(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              '⚡ 2X XP Booster Active! All completed lessons earn double XP.',
                            ),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold500,
                          borderRadius: BorderRadius.circular(AppRadius.chip),
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.gold700,
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.bolt,
                              color: AppColors.forest900,
                              size: 14,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '2X',
                              style: AppTypography.labelBold.copyWith(
                                color: AppColors.forest900,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      )
                          .animate(onPlay: (c) => c.repeat(reverse: true))
                          .shimmer(duration: 1200.ms, color: Colors.white70)
                          .scale(
                            begin: const Offset(0.96, 0.96),
                            end: const Offset(1.04, 1.04),
                            duration: 800.ms,
                          ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  StreakIndicator(
                    streakDays: user?.streakDays ?? 0,
                    onTap: () => StreakDashboardScreen.show(context),
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        useRootNavigator: true,
                        backgroundColor: AppColors.cardColor(context),
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(AppRadius.modal),
                          ),
                        ),
                        builder: (bottomSheetContext) => HeartRefillModalDialog(
                          currentHearts: heartsCount,
                          onRefillPractice: () {
                            Navigator.of(bottomSheetContext).pop();
                            ref.read(heartsProvider.notifier).refillHearts();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Practice completed! +1 Heart restored. 💖',
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.semanticRed.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.semanticRed.withValues(alpha: 0.5),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            offset: const Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.favorite,
                            color: AppColors.semanticRed,
                            size: 15,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '$heartsCount',
                            key: ValueKey('hearts_$heartsCount'),
                            style: AppTypography.labelBold.copyWith(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ).animate().scale(
                            duration: 300.ms,
                            curve: Curves.easeOutBack,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () => context.push('/shop'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.gold500.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.gold500.withValues(alpha: 0.5),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            offset: const Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.diamond,
                            color: AppColors.gold400,
                            size: 16,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${user?.crystals ?? 0}',
                            key: ValueKey('crystals_${user?.crystals ?? 0}'),
                            style: AppTypography.labelBold.copyWith(
                              color: AppColors.gold400,
                              fontSize: 12,
                            ),
                          ).animate().scale(
                            duration: 300.ms,
                            curve: Curves.easeOutBack,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.notifications_outlined,
                          color: Colors.white,
                          size: 22,
                        ),
                        onPressed: () => context.push('/notifications'),
                        tooltip: RegionalStrings.get(
                          langCode,
                          'notificationsTitle',
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      if (unreadCount > 0)
                        Positioned(
                          right: 4,
                          top: 4,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: AppColors.semanticRed,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 14,
                              minHeight: 14,
                            ),
                            child: Text(
                              '$unreadCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          )
                              .animate(onPlay: (c) => c.repeat(reverse: true))
                              .scale(
                                begin: const Offset(0.9, 0.9),
                                end: const Offset(1.15, 1.15),
                                duration: 700.ms,
                                curve: Curves.easeInOut,
                              ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 2),
                  GestureDetector(
                    onTap: () => context.go('/profile'),
                    child: Container(
                      padding: hasFrame ? const EdgeInsets.all(2) : EdgeInsets.zero,
                      decoration: hasFrame
                          ? BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: AppColors.getFrameGradient(
                                user?.equippedFrame,
                              ),
                              border:
                                  AppColors.getFrameGradient(user?.equippedFrame) ==
                                      null
                                  ? Border.all(color: AppColors.gold500, width: 2.0)
                                  : null,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.getFrameShadowColor(
                                    user?.equippedFrame,
                                  ).withValues(alpha: 0.6),
                                  blurRadius: 4,
                                  spreadRadius: 0.5,
                                ),
                              ],
                            )
                          : null,
                      child: CircleAvatar(
                        radius: 17,
                        backgroundColor: AppColors.gold500,
                        backgroundImage: getAvatarImage(user?.avatarUrl),
                        child:
                            (user == null ||
                                user.avatarUrl == null ||
                                user.avatarUrl!.isEmpty)
                            ? Text(
                                (user != null && user.name.isNotEmpty)
                                    ? user.name.substring(0, 1).toUpperCase()
                                    : 'L',
                                style: AppTypography.labelBold.copyWith(
                                  color: AppColors.forest900,
                                  fontSize: 13,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
