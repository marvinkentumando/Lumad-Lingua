import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../config/app_config.dart';
import '../../utils/constants.dart';
import '../../utils/level_helper.dart';
import '../../models/user_model.dart';
import '../../data/mock_users.dart';
import '../../providers/auth_provider.dart';
import '../../providers/localization_provider.dart';
import '../../utils/app_localizations.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/brand_filter_chip.dart';
import '../../widgets/gamification/xp_badge.dart';
import '../../widgets/gamification/streak_indicator.dart';
import '../../widgets/common/guest_lock_dialog.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/lumad_detail_navbar.dart';

ImageProvider? getAvatarImage(String? url) {
  if (url == null || url.isEmpty) return null;
  if (url.startsWith('http://') ||
      url.startsWith('https://') ||
      url.startsWith('blob:')) {
    return NetworkImage(url);
  }
  if (url.startsWith('assets/')) return AssetImage(url);
  if (!kIsWeb) {
    try {
      final file = File(url);
      if (file.existsSync()) {
        return FileImage(file);
      }
    } catch (_) {}
  }
  return null;
}

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  String _selectedPeriod = 'All-Time';
  final List<String> _periods = const ['Weekly', 'Monthly', 'All-Time'];

  static int _calculatePeriodXp(UserModel user, String selectedPeriod) {
    if (selectedPeriod == 'All-Time') {
      return user.totalXp;
    } else if (selectedPeriod == 'Monthly') {
      return (user.weeklyXp * 4).clamp(0, user.totalXp > 0 ? user.totalXp : 1);
    } else {
      return user.weeklyXp > 0 ? user.weeklyXp : (user.totalXp * 0.25).toInt();
    }
  }

  int _getPeriodXp(UserModel user) => _calculatePeriodXp(user, _selectedPeriod);

  Widget _buildUserAvatar({
    required UserModel user,
    required double radius,
    Color? fallbackBgColor,
    double fontSize = 14,
  }) {
    final hasFrame =
        user.equippedFrame != null && user.equippedFrame!.isNotEmpty;
    final frameGradient = AppColors.getFrameGradient(user.equippedFrame);
    final shadowColor = AppColors.getFrameShadowColor(user.equippedFrame);

    final avatarWidget = CircleAvatar(
      radius: radius,
      backgroundColor: fallbackBgColor ?? AppColors.gold500,
      backgroundImage: getAvatarImage(user.avatarUrl),
      child: (user.avatarUrl == null || user.avatarUrl!.isEmpty)
          ? Text(
              user.name.isNotEmpty
                  ? user.name.substring(0, 1).toUpperCase()
                  : 'L',
              style: AppTypography.labelBold.copyWith(
                color: AppColors.forest900,
                fontSize: fontSize,
              ),
            )
          : null,
    );

    if (!hasFrame) {
      return avatarWidget;
    }

    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: frameGradient,
        border: frameGradient == null
            ? Border.all(color: AppColors.gold500, width: 2.0)
            : null,
        boxShadow: [
          BoxShadow(
            color: shadowColor.withValues(alpha: 0.6),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
      child: avatarWidget,
    );
  }

  void _showLearnerDetailsDialog(
    BuildContext context,
    UserModel user,
    int rank,
  ) {
    HapticFeedback.lightImpact();
    final level = LevelHelper.calculateLevel(user.totalXp);
    final hasCustomBadge = user.inventory.contains(
      'leaderboard_badge_customizer',
    );

    String rankTitle = 'Mansaka Scholar';
    if (level < 3) {
      rankTitle = 'Beginning Learner';
    } else if (level < 5) {
      rankTitle = 'Growing Speaker';
    } else if (level < 8) {
      rankTitle = 'Confident Communicator';
    } else if (level < 11) {
      rankTitle = 'Fluent Achiever';
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.forest800,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        title: Row(
          children: [
            _buildUserAvatar(user: user, radius: 22, fontSize: 18),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          user.name,
                          style: AppTypography.h3.copyWith(color: Colors.white),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (hasCustomBadge) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.workspace_premium,
                          color: AppColors.gold500,
                          size: 16,
                        ),
                      ],
                    ],
                  ),
                  Text(
                    'Global Rank #$rank',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.gold400,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.forest900,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.forest700),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Title & Rank',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.creamBorder,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            rankTitle,
                            style: AppTypography.labelBold.copyWith(
                              color: AppColors.gold400,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Level',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.creamBorder,
                          ),
                        ),
                        Text(
                          'Level $level',
                          style: AppTypography.labelBold.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total XP',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.creamBorder,
                          ),
                        ),
                        XPBadge(xp: user.totalXp),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Streak',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.creamBorder,
                          ),
                        ),
                        StreakIndicator(streakDays: user.streakDays),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          BrandButton(
            text: RegionalStrings.get(ref.read(localizationProvider), 'close'),
            type: BrandButtonType.primary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authStateProvider).value;
    final langCode = ref.watch(localizationProvider);

    return Scaffold(
      appBar: LumadDetailNavbar(
        title: RegionalStrings.get(langCode, 'globalLeaderboard'),
      ),
      body: LumadBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .orderBy('totalXp', descending: true)
                      .limit(50)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: AppColors.semanticRed,
                                size: 48,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Could not load online leaderboard',
                                style: AppTypography.h3,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Showing local community rankings instead.',
                                style: AppTypography.caption,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    List<UserModel> learners = [];

                    if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                      learners = snapshot.data!.docs.map((doc) {
                        final data = doc.data();
                        data['id'] = doc.id;
                        return UserModel.fromJson(data);
                      }).toList();
                    } else {
                      learners = AppConfig.isMockBackend
                          ? List.from(mockGlobalLeaderboard)
                          : [];
                    }

                    learners.sort(
                      (a, b) => _calculatePeriodXp(b, _selectedPeriod)
                          .compareTo(_calculatePeriodXp(a, _selectedPeriod)),
                    );

                    if (learners.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.emoji_events_outlined,
                                size: 64,
                                color: AppColors.gold500,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                'No learners found',
                                style: AppTypography.h3.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Check back later for active leaderboard rankings.',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.creamBorder,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final top1 = learners.isNotEmpty ? learners[0] : null;
                    final top2 = learners.length > 1 ? learners[1] : null;
                    final top3 = learners.length > 2 ? learners[2] : null;
                    final rest = learners.length > 3
                        ? learners.sublist(3)
                        : <UserModel>[];

                    // Determine current user's rank
                    int myRank = -1;
                    if (currentUser != null) {
                      myRank =
                          learners.indexWhere(
                            (u) =>
                                u.id == currentUser.id ||
                                u.email == currentUser.email,
                          ) +
                          1;
                    }

                    return Column(
                      children: [
                        Expanded(
                          child: CustomScrollView(
                            slivers: [
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Time-Period Filter Pills
                                      SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: Row(
                                          children: _periods.map((period) {
                                            final isSelected =
                                                _selectedPeriod == period;
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                right: 8.0,
                                              ),
                                              child: BrandFilterChip(
                                                label: period,
                                                isSelected: isSelected,
                                                onSelected: (_) {
                                                  HapticFeedback.selectionClick();
                                                  setState(
                                                    () => _selectedPeriod =
                                                        period,
                                                  );
                                                },
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ),
                                      if (_selectedPeriod == 'Weekly') ...[
                                        const SizedBox(height: AppSpacing.sm),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.gold500.withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(AppRadius.chip),
                                            border: Border.all(color: AppColors.gold500.withValues(alpha: 0.4)),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.timer_outlined,
                                                color: AppColors.gold500,
                                                size: 16,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                'Weekly League Reset in 2d 14h',
                                                style: AppTypography.caption.copyWith(
                                                  color: AppColors.gold400,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: AppSpacing.md),

                                      // Top 3 Podium Card (3D Tactile Styling & Step Elevations)
                                      BrandCard(
                                        backgroundColor: AppColors.gold500,
                                        border: Border.all(
                                          color: AppColors.gold700,
                                          width: 2,
                                        ),
                                        child: DefaultTextStyle(
                                          style: const TextStyle(
                                            color: AppColors.forest900,
                                          ),
                                          child: Column(
                                            children: [
                                              Text(
                                                'GLOBAL TOP LEARNERS ($_selectedPeriod)',
                                                style: AppTypography.labelBold
                                                    .copyWith(
                                                      color:
                                                          AppColors.forest900,
                                                      letterSpacing: 1.2,
                                                    ),
                                              ),
                                              const SizedBox(
                                                height: AppSpacing.md,
                                              ),
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceEvenly,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.end,
                                                children: [
                                                  // Rank 2 (Silver)
                                                  if (top2 != null)
                                                    Expanded(
                                                      child:
                                                          _buildPodiumUser(
                                                                context,
                                                                top2,
                                                                2,
                                                                AppColors
                                                                    .forest700,
                                                              )
                                                              .animate()
                                                              .slideY(
                                                                begin: 0.3,
                                                                end: 0,
                                                                duration:
                                                                    400.ms,
                                                                curve: Curves
                                                                    .easeOutBack,
                                                                delay: 150.ms,
                                                              )
                                                              .fadeIn(),
                                                    ),

                                                  // Rank 1 (Gold)
                                                  if (top1 != null)
                                                    Expanded(
                                                      child:
                                                          _buildPodiumUser(
                                                                context,
                                                                top1,
                                                                1,
                                                                AppColors
                                                                    .forest900,
                                                              )
                                                              .animate()
                                                              .slideY(
                                                                begin: 0.3,
                                                                end: 0,
                                                                duration:
                                                                    400.ms,
                                                                curve: Curves
                                                                    .easeOutBack,
                                                                delay: 300.ms,
                                                              )
                                                              .fadeIn(),
                                                    ),

                                                  // Rank 3 (Bronze)
                                                  if (top3 != null)
                                                    Expanded(
                                                      child:
                                                          _buildPodiumUser(
                                                                context,
                                                                top3,
                                                                3,
                                                                AppColors
                                                                    .forest700,
                                                              )
                                                              .animate()
                                                              .slideY(
                                                                begin: 0.3,
                                                                end: 0,
                                                                duration:
                                                                    400.ms,
                                                                curve: Curves
                                                                    .easeOutBack,
                                                                delay: 50.ms,
                                                              )
                                                              .fadeIn(),
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.lg),

                                      // Leaderboard Roster Header
                                      Text(
                                        RegionalStrings.get(
                                          langCode,
                                          'rankings',
                                        ),
                                        style: AppTypography.h3,
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                    ],
                                  ),
                                ),
                              ),
                              // SliverList for Ranks #4 and beyond (Lazy loading optimization for large datasets)
                              SliverPadding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                ),
                                sliver: SliverList(
                                  delegate: SliverChildBuilderDelegate((
                                    context,
                                    index,
                                  ) {
                                    final user = rest[index];
                                    final rank = index + 4;
                                    final isMe =
                                        currentUser != null &&
                                        (user.id == currentUser.id ||
                                            user.email == currentUser.email);
                                    final hasCustomBadge = user.inventory
                                        .contains(
                                          'leaderboard_badge_customizer',
                                        );

                                    final itemCard = Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 8.0,
                                      ),
                                      child: AppCard(
                                        onTap: () => _showLearnerDetailsDialog(
                                          context,
                                          user,
                                          rank,
                                        ),
                                        backgroundColor: isMe
                                            ? AppColors.forest500
                                            : AppColors.creamSurface,
                                        border: isMe
                                            ? Border.all(
                                                color: AppColors.gold500,
                                                width: 2.0,
                                              )
                                            : null,
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 32,
                                              height: 32,
                                              decoration: BoxDecoration(
                                                color: isMe
                                                    ? AppColors.gold500
                                                    : AppColors.forest700,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Center(
                                                child: Text(
                                                  '#$rank',
                                                  style: AppTypography.mono
                                                      .copyWith(
                                                        color: isMe
                                                            ? AppColors
                                                                  .forest900
                                                            : Colors.white,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 11,
                                                      ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.xs,
                                            ),
                                            _buildUserAvatar(
                                              user: user,
                                              radius: 18,
                                              fontSize: 13,
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.sm,
                                            ),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Flexible(
                                                        child: Text(
                                                          user.name +
                                                              (isMe
                                                                  ? ' (You)'
                                                                  : '') +
                                                              (user.equippedFrame == 'badge_inabal_weave'
                                                                  ? ' 🧵'
                                                                  : user.equippedFrame == 'badge_dagmay_pattern'
                                                                  ? ' 🪡'
                                                                  : '') +
                                                              (user.inventory
                                                                      .contains(
                                                                        'effect_gold_name_glow',
                                                                      )
                                                                  ? ' ✨'
                                                                  : ''),
                                                          style: AppTypography.lessonTitle.copyWith(
                                                            color:
                                                                user.inventory
                                                                    .contains(
                                                                      'effect_gold_name_glow',
                                                                    )
                                                                ? AppColors
                                                                      .gold400
                                                                : (isMe
                                                                      ? Colors
                                                                            .white
                                                                      : AppColors
                                                                            .creamText),
                                                            fontSize: 16,
                                                            fontWeight:
                                                                user.inventory
                                                                    .contains(
                                                                      'effect_gold_name_glow',
                                                                    )
                                                                ? FontWeight
                                                                      .bold
                                                                : FontWeight
                                                                      .normal,
                                                          ),
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ),
                                                      if (hasCustomBadge) ...[
                                                        const SizedBox(
                                                          width: 6,
                                                        ),
                                                        Container(
                                                          padding:
                                                              const EdgeInsets.all(
                                                                2,
                                                              ),
                                                          decoration:
                                                              const BoxDecoration(
                                                                color: AppColors
                                                                    .gold500,
                                                                shape: BoxShape
                                                                    .circle,
                                                              ),
                                                          child: const Icon(
                                                            Icons
                                                                .workspace_premium,
                                                            color: AppColors
                                                                .forest900,
                                                            size: 14,
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Row(
                                                    children: [
                                                      StreakIndicator(
                                                        streakDays:
                                                            user.streakDays,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      XPBadge(
                                                        xp: _getPeriodXp(user),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const Icon(
                                              Icons.chevron_right_rounded,
                                              color: AppColors.creamBorder,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );

                                    if (_selectedPeriod == 'Weekly') {
                                      if (rank == 4) {
                                        return Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              margin: const EdgeInsets.only(
                                                bottom: 8,
                                                top: 4,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: AppColors.semanticGreen
                                                    .withValues(alpha: 0.2),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      AppRadius.chip,
                                                    ),
                                                border: Border.all(
                                                  color:
                                                      AppColors.semanticGreen,
                                                  width: 1,
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    Icons.arrow_upward,
                                                    color:
                                                        AppColors.semanticGreen,
                                                    size: 14,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'PROMOTION ZONE (Top 3 Promoted)',
                                                    style: AppTypography.caption
                                                        .copyWith(
                                                          color: AppColors
                                                              .semanticGreen,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 10,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            itemCard,
                                          ],
                                        );
                                      } else if (rank == 8) {
                                        return Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              margin: const EdgeInsets.only(
                                                bottom: 8,
                                                top: 12,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: AppColors.semanticRed
                                                    .withValues(alpha: 0.2),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      AppRadius.chip,
                                                    ),
                                                border: Border.all(
                                                  color: AppColors.semanticRed,
                                                  width: 1,
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    Icons.arrow_downward,
                                                    color:
                                                        AppColors.semanticRed,
                                                    size: 14,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'DEMOTION ZONE (Bottom Ranks Demoted)',
                                                    style: AppTypography.caption
                                                        .copyWith(
                                                          color:
                                                              AppColors
                                                                  .semanticRed,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 10,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            itemCard,
                                          ],
                                        );
                                      }
                                    }
                                    return itemCard;
                                  }, childCount: rest.length),
                                ),
                              ),
                              const SliverToBoxAdapter(
                                child: SizedBox(height: AppSpacing.xl),
                              ),
                            ],
                          ),
                        ),

                        // Tactile Sticky Bottom Banner for Guest vs Signed-In Learner
                        if (currentUser == null)
                          GestureDetector(
                            onTap: () => showGuestLockDialog(
                              context,
                              title: 'Global Ranks Locked 🔒',
                              message: 'Guests cannot appear on the global leaderboard or track public rankings.',
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: const BoxDecoration(
                                color: AppColors.forest700,
                                border: Border(
                                  top: BorderSide(
                                    color: AppColors.forest600,
                                    width: 1.0,
                                  ),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black38,
                                    blurRadius: 8,
                                    offset: Offset(0, -2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  const CircleAvatar(
                                    backgroundColor: AppColors.gold500,
                                    child: Icon(
                                      Icons.lock,
                                      color: AppColors.forest900,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Exploring as Guest',
                                          style: AppTypography.h3.copyWith(
                                            color: Colors.white,
                                            fontSize: 15,
                                          ),
                                        ),
                                        Text(
                                          'Sign in to compete for top ranks on Global Leaderboards',
                                          style: AppTypography.caption.copyWith(
                                            color: AppColors.creamBorder,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right,
                                    color: AppColors.gold500,
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          GestureDetector(
                            onTap: () => _showLearnerDetailsDialog(
                              context,
                              currentUser,
                              myRank > 0 ? myRank : 99,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: const BoxDecoration(
                                color: AppColors.forest700,
                                border: Border(
                                  top: BorderSide(
                                    color: AppColors.forest600,
                                    width: 1.0,
                                  ),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black38,
                                    blurRadius: 8,
                                    offset: Offset(0, -2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  _buildUserAvatar(
                                    user: currentUser,
                                    radius: 18,
                                    fontSize: 13,
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.gold500,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      myRank > 0 ? '#$myRank' : 'Top',
                                      style: AppTypography.mono.copyWith(
                                        color: AppColors.forest900,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                '${currentUser.name} (Your Rank)',
                                                style: AppTypography.h3
                                                    .copyWith(
                                                      color: Colors.white,
                                                      fontSize: 15,
                                                    ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (currentUser.inventory.contains(
                                              'leaderboard_badge_customizer',
                                            )) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding: const EdgeInsets.all(
                                                  2,
                                                ),
                                                decoration: const BoxDecoration(
                                                  color: AppColors.gold500,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.workspace_premium,
                                                  color: AppColors.forest900,
                                                  size: 14,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        Text(
                                          '${_getPeriodXp(currentUser)} Total XP • ${currentUser.streakDays} Day Streak',
                                          style: AppTypography.caption.copyWith(
                                            color: AppColors.creamBorder,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  XPBadge(xp: _getPeriodXp(currentUser)),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPodiumUser(
    BuildContext context,
    UserModel user,
    int rank,
    Color badgeColor,
  ) {
    final hasCustomBadge = user.inventory.contains(
      'leaderboard_badge_customizer',
    );
    final double stepHeight = rank == 1 ? 120.0 : (rank == 2 ? 90.0 : 70.0);
    final periodXp = _getPeriodXp(user);

    // Distinct Metallic Step Gradients & High-Contrast Accents
    final Gradient stepGradient;
    final Border stepBorder;
    final Color rankTextColor;
    final List<BoxShadow> stepShadows;

    if (rank == 1) {
      // Rank 1 (Gold): Vibrant metallic gold gradient (#FFD700 -> #FFA000) with high-contrast text
      stepGradient = const LinearGradient(
        colors: [Color(0xFFFFE082), Color(0xFFFFD700), Color(0xFFFFA000)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );
      stepBorder = Border.all(color: const Color(0xFFFF8F00), width: 2.0);
      rankTextColor = AppColors.forest900;
      stepShadows = [
        BoxShadow(
          color: const Color(0xFFFFB300).withValues(alpha: 0.45),
          blurRadius: 10,
          spreadRadius: 2,
          offset: const Offset(0, 3),
        ),
      ];
    } else if (rank == 2) {
      // Rank 2 (Silver): Brushed silver/chrome gradient (#CFD8DC -> #90A4AE)
      stepGradient = const LinearGradient(
        colors: [Color(0xFFF5F5F5), Color(0xFFCFD8DC), Color(0xFF90A4AE)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );
      stepBorder = Border.all(color: const Color(0xFF78909C), width: 1.5);
      rankTextColor = const Color(0xFF263238);
      stepShadows = const [
        BoxShadow(color: Colors.black26, offset: Offset(0, 3), blurRadius: 6),
      ];
    } else {
      // Rank 3 (Bronze): Rich copper/bronze gradient (#D7CCC8 -> #8D6E63)
      stepGradient = const LinearGradient(
        colors: [Color(0xFFEFEBE9), Color(0xFFD7CCC8), Color(0xFF8D6E63)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );
      stepBorder = Border.all(color: const Color(0xFF6D4C41), width: 1.5);
      rankTextColor = const Color(0xFF3E2723);
      stepShadows = const [
        BoxShadow(color: Colors.black26, offset: Offset(0, 3), blurRadius: 6),
      ];
    }

    // Staggered entry animation delay: #3 first (0ms delay), #2 second (150ms delay), #1 last (300ms delay)
    final int animationDelayMs = rank == 3 ? 0 : (rank == 2 ? 150 : 300);

    // Build Podium Step Widget
    Widget stepWidget = Container(
      key: ValueKey('step_${rank}_${_selectedPeriod}_${user.id}'),
      width: double.infinity,
      height: stepHeight,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        gradient: stepGradient,
        border: stepBorder,
        boxShadow: stepShadows,
      ),
      child: Center(
        child: Text(
          '#$rank',
          style: AppTypography.h1.copyWith(
            color: rankTextColor,
            fontSize: rank == 1 ? 28 : 22,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );

    // Continuous Shimmer / Particle Light Beam Effect on #1 Rank Step
    if (rank == 1) {
      stepWidget = stepWidget
          .animate(onPlay: (controller) => controller.repeat(reverse: true))
          .shimmer(
            duration: 1600.ms,
            color: Colors.white.withValues(alpha: 0.65),
          );
    }

    // Apply Staggered Entry Slide Animation
    stepWidget = stepWidget
        .animate(key: ValueKey('step_anim_${rank}_$_selectedPeriod'))
        .slideY(
          begin: 0.35,
          end: 0.0,
          delay: Duration(milliseconds: animationDelayMs),
          duration: 400.ms,
          curve: Curves.easeOutBack,
        );

    return GestureDetector(
      onTap: () => _showLearnerDetailsDialog(context, user, rank),
      child: Semantics(
        button: true,
        label: 'Rank $rank, ${user.name}, $periodXp XP',
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (hasCustomBadge)
              Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: AppColors.gold500,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.workspace_premium,
                  color: AppColors.forest900,
                  size: 14,
                ),
              )
            else
              const SizedBox(height: 16),
            const SizedBox(height: 4),
            _buildUserAvatar(
              user: user,
              radius: rank == 1 ? 26 : 20,
              fallbackBgColor: badgeColor,
              fontSize: rank == 1 ? 16 : 14,
            ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                user.name +
                    (user.equippedFrame == 'badge_inabal_weave'
                        ? ' 🧵'
                        : user.equippedFrame == 'badge_dagmay_pattern'
                        ? ' 🪡'
                        : '') +
                    (user.inventory.contains('effect_gold_name_glow')
                        ? ' ✨'
                        : ''),
                style: AppTypography.lessonTitle.copyWith(
                  color: user.inventory.contains('effect_gold_name_glow')
                      ? AppColors.gold700
                      : AppColors.forest900,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 2),

            // Smooth Count-Up Animation for XP Numbers
            TweenAnimationBuilder<int>(
              key: ValueKey('xp_anim_${user.id}_$_selectedPeriod'),
              tween: IntTween(begin: 0, end: periodXp),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, currentXp, child) {
                return Text(
                  '$currentXp XP',
                  style: AppTypography.xpValue.copyWith(
                    color: AppColors.forest900,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                );
              },
            ),
            const SizedBox(height: 8),
            stepWidget,
          ],
        ),
      ),
    );
  }
}
