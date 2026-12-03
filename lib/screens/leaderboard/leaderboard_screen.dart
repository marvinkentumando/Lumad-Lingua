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
import '../../widgets/common/lumad_top_navbar.dart';
import '../../widgets/gamification/xp_badge.dart';
import '../../widgets/gamification/streak_indicator.dart';
import '../../widgets/common/guest_lock_dialog.dart';
import '../../widgets/common/lumad_background.dart';

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  String _selectedPeriod = 'All-Time';
  final List<String> _periods = ['Weekly', 'Monthly', 'All-Time'];

  int _getPeriodXp(UserModel user) {
    if (_selectedPeriod == 'All-Time') {
      return user.totalXp;
    } else if (_selectedPeriod == 'Monthly') {
      return (user.weeklyXp * 4).clamp(0, user.totalXp > 0 ? user.totalXp : 1);
    } else {
      return user.weeklyXp > 0 ? user.weeklyXp : (user.totalXp * 0.25).toInt();
    }
  }

  void _showLearnerDetailsDialog(BuildContext context, UserModel user, int rank) {
    HapticFeedback.lightImpact();
    final level = LevelHelper.calculateLevel(user.totalXp);
    final hasCustomBadge = user.inventory.contains('leaderboard_badge_customizer');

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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.modal)),
        title: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.gold500,
              child: Text(
                user.name.isNotEmpty ? user.name.substring(0, 1).toUpperCase() : 'L',
                style: AppTypography.labelBold.copyWith(color: AppColors.forest900, fontSize: 18),
              ),
            ),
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
                        const Icon(Icons.workspace_premium, color: AppColors.gold500, size: 16),
                      ],
                    ],
                  ),
                  Text('Global Rank #$rank', style: AppTypography.caption.copyWith(color: AppColors.gold400, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
        content: Column(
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
                      Text('Title & Rank', style: AppTypography.caption.copyWith(color: AppColors.creamBorder)),
                      Text(rankTitle, style: AppTypography.labelBold.copyWith(color: AppColors.gold400, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Level', style: AppTypography.caption.copyWith(color: AppColors.creamBorder)),
                      Text('Level $level', style: AppTypography.labelBold.copyWith(color: Colors.white)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total XP', style: AppTypography.caption.copyWith(color: AppColors.creamBorder)),
                      XPBadge(xp: user.totalXp),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Streak', style: AppTypography.caption.copyWith(color: AppColors.creamBorder)),
                      StreakIndicator(streakDays: user.streakDays),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          BrandButton(
            text: RegionalStrings.get(ref.watch(localizationProvider), 'close'),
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
      appBar: LumadTopNavbar(title: RegionalStrings.get(langCode, 'globalLeaderboard')),
      body: LumadBackground(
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
                    const Icon(Icons.error_outline, color: AppColors.semanticRed, size: 48),
                    const SizedBox(height: AppSpacing.sm),
                    Text('Could not load online leaderboard', style: AppTypography.h3),
                    const SizedBox(height: 4),
                    Text('Showing local community rankings instead.', style: AppTypography.caption, textAlign: TextAlign.center),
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
            learners = AppConfig.isMockBackend ? List.from(mockGlobalLeaderboard) : [];
          }

          learners.sort((a, b) => _getPeriodXp(b).compareTo(_getPeriodXp(a)));

          if (learners.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.emoji_events_outlined, size: 64, color: AppColors.gold500),
                    const SizedBox(height: AppSpacing.md),
                    Text('No learners found', style: AppTypography.h3.copyWith(color: Colors.white)),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Check back later for active leaderboard rankings.', style: AppTypography.caption.copyWith(color: AppColors.creamBorder), textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }

          final top1 = learners.isNotEmpty ? learners[0] : null;
          final top2 = learners.length > 1 ? learners[1] : null;
          final top3 = learners.length > 2 ? learners[2] : null;
          final rest = learners.length > 3 ? learners.sublist(3) : <UserModel>[];

          // Determine current user's rank
          int myRank = -1;
          if (currentUser != null) {
            myRank = learners.indexWhere((u) => u.id == currentUser.id || u.email == currentUser.email) + 1;
          }

          return SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Time-Period Filter Pills
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: _periods.map((period) {
                                    final isSelected = _selectedPeriod == period;
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 8.0),
                                      child: BrandFilterChip(
                                        label: period,
                                        isSelected: isSelected,
                                        onSelected: (_) {
                                          HapticFeedback.selectionClick();
                                          setState(() => _selectedPeriod = period);
                                        },
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),

                              // Top 3 Podium Card (3D Tactile Styling & Step Elevations)
                              BrandCard(
                                backgroundColor: AppColors.gold500,
                                border: Border.all(color: AppColors.gold700, width: 2),
                                child: DefaultTextStyle(
                                  style: const TextStyle(color: AppColors.forest900),
                                  child: Column(
                                    children: [
                                      Text(
                                        'GLOBAL TOP LEARNERS ($_selectedPeriod)',
                                        style: AppTypography.labelBold.copyWith(
                                          color: AppColors.forest900,
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          // Rank 2 (Silver)
                                          if (top2 != null)
                                            Expanded(
                                              child: _buildPodiumUser(
                                                context,
                                                top2,
                                                2,
                                                AppColors.forest700,
                                              ),
                                            ),

                                          // Rank 1 (Gold)
                                          if (top1 != null)
                                            Expanded(
                                              child: _buildPodiumUser(
                                                context,
                                                top1,
                                                1,
                                                AppColors.forest900,
                                              ),
                                            ),

                                          // Rank 3 (Bronze)
                                          if (top3 != null)
                                            Expanded(
                                              child: _buildPodiumUser(
                                                context,
                                                top3,
                                                3,
                                                AppColors.forest700,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),

                              // Leaderboard Roster Header
                              Text(RegionalStrings.get(langCode, 'rankings'), style: AppTypography.h3),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                          ),
                        ),
                      ),
                      // SliverList for Ranks #4 and beyond (Lazy loading optimization for large datasets)
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final user = rest[index];
                              final rank = index + 4;
                              final isMe = currentUser != null && (user.id == currentUser.id || user.email == currentUser.email);
                              final hasCustomBadge = user.inventory.contains('leaderboard_badge_customizer');

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: AppCard(
                                  onTap: () => _showLearnerDetailsDialog(context, user, rank),
                                  backgroundColor: isMe ? AppColors.forest500 : AppColors.creamSurface,
                                  border: isMe ? Border.all(color: AppColors.gold500, width: 2.0) : null,
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: isMe ? AppColors.gold500 : AppColors.forest700,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: Text(
                                            '#$rank',
                                            style: AppTypography.mono.copyWith(
                                              color: isMe ? AppColors.forest900 : Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    user.name + (isMe ? ' (You)' : '') + 
                                                    (user.equippedFrame == 'badge_inabal_weave' ? ' 🧵' : user.equippedFrame == 'badge_dagmay_pattern' ? ' 🪡' : '') + 
                                                    (user.inventory.contains('effect_gold_name_glow') ? ' ✨' : ''),
                                                    style: AppTypography.lessonTitle.copyWith(
                                                      color: user.inventory.contains('effect_gold_name_glow') ? AppColors.gold400 : (isMe ? Colors.white : AppColors.creamText),
                                                      fontSize: 16,
                                                      fontWeight: user.inventory.contains('effect_gold_name_glow') ? FontWeight.bold : FontWeight.normal,
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                if (hasCustomBadge) ...[
                                                  const SizedBox(width: 6),
                                                  Container(
                                                    padding: const EdgeInsets.all(2),
                                                    decoration: const BoxDecoration(
                                                      color: AppColors.gold500,
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: const Icon(Icons.workspace_premium, color: AppColors.forest900, size: 14),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                StreakIndicator(streakDays: user.streakDays),
                                                const SizedBox(width: 8),
                                                XPBadge(xp: _getPeriodXp(user)),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right_rounded, color: AppColors.creamText3),
                                    ],
                                  ),
                                ),
                              );
                            },
                            childCount: rest.length,
                          ),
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
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.forest700,
                        border: Border.all(color: AppColors.gold500, width: 1.5),
                        boxShadow: const [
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
                            child: Icon(Icons.lock, color: AppColors.forest900, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Exploring as Guest',
                                  style: AppTypography.h3.copyWith(color: Colors.white, fontSize: 15),
                                ),
                                Text(
                                  'Sign in to compete for top ranks on Global Leaderboards',
                                  style: AppTypography.caption.copyWith(color: AppColors.creamBorder, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: AppColors.gold500),
                        ],
                      ),
                    ),
                  )
                else
                  GestureDetector(
                    onTap: () => _showLearnerDetailsDialog(context, currentUser, myRank > 0 ? myRank : 99),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.forest700,
                        border: Border.all(color: AppColors.gold500, width: 1.5),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black38,
                            blurRadius: 8,
                            offset: Offset(0, -2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.gold500,
                            child: Text(
                              myRank > 0 ? '#$myRank' : 'Top',
                              style: AppTypography.mono.copyWith(color: AppColors.forest900, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        '${currentUser.name} (Your Rank)',
                                        style: AppTypography.h3.copyWith(color: Colors.white, fontSize: 15),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (currentUser.inventory.contains('leaderboard_badge_customizer')) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: AppColors.gold500,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.workspace_premium, color: AppColors.forest900, size: 14),
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  '${_getPeriodXp(currentUser)} Total XP • ${currentUser.streakDays} Day Streak',
                                  style: AppTypography.caption.copyWith(color: AppColors.creamBorder),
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
            ),
          );
        },
      ),
    ),
  );
  }

  Widget _buildPodiumUser(BuildContext context, UserModel user, int rank, Color badgeColor) {
    final hasCustomBadge = user.inventory.contains('leaderboard_badge_customizer');
    final double stepHeight = rank == 1 ? 120.0 : (rank == 2 ? 90.0 : 70.0);

    final stepGradient = rank == 1
        ? const LinearGradient(colors: [Color(0xFF030A04), Color(0xFF1E3A22), Color(0xFF030A04)], begin: Alignment.topCenter, end: Alignment.bottomCenter)
        : (rank == 2
            ? const LinearGradient(colors: [Color(0xFF263238), Color(0xFF37474F), Color(0xFF263238)], begin: Alignment.topCenter, end: Alignment.bottomCenter)
            : const LinearGradient(colors: [Color(0xFF3E2723), Color(0xFF4E342E), Color(0xFF3E2723)], begin: Alignment.topCenter, end: Alignment.bottomCenter));

    return GestureDetector(
      onTap: () => _showLearnerDetailsDialog(context, user, rank),
      child: Semantics(
        button: true,
        label: 'Rank $rank, ${user.name}, ${_getPeriodXp(user)} XP',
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
                child: const Icon(Icons.workspace_premium, color: AppColors.forest900, size: 14),
              )
            else
              const SizedBox(height: 16),
            const SizedBox(height: 4),
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: rank == 1 ? AppColors.gold500 : Colors.transparent, width: 2.5),
                boxShadow: [
                  if (rank == 1)
                    BoxShadow(color: AppColors.gold500.withValues(alpha: 0.5), blurRadius: 10, spreadRadius: 2),
                ],
              ),
              child: CircleAvatar(
                radius: rank == 1 ? 26 : 20,
                backgroundColor: badgeColor,
                child: Text(
                  user.name.isNotEmpty ? user.name.substring(0, 1).toUpperCase() : 'L',
                  style: AppTypography.displayNumber.copyWith(color: Colors.white, fontSize: rank == 1 ? 16 : 14),
                ),
              ),
            ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                user.name + 
                (user.equippedFrame == 'badge_inabal_weave' ? ' 🧵' : user.equippedFrame == 'badge_dagmay_pattern' ? ' 🪡' : '') + 
                (user.inventory.contains('effect_gold_name_glow') ? ' ✨' : ''),
                style: AppTypography.lessonTitle.copyWith(
                  color: user.inventory.contains('effect_gold_name_glow') ? AppColors.gold700 : AppColors.forest900,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${_getPeriodXp(user)} XP',
              style: AppTypography.xpValue.copyWith(color: AppColors.forest900, fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              height: stepHeight,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                gradient: stepGradient,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                border: Border.all(color: AppColors.gold700, width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    offset: Offset(0, 3),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  '#$rank',
                  style: AppTypography.h1.copyWith(
                    color: AppColors.gold400,
                    fontSize: rank == 1 ? 28 : 22,
                  ),
                ),
              ),
            ).animate().slideY(begin: 0.3, end: 0, duration: Duration(milliseconds: 300 + rank * 100), curve: Curves.easeOut),
          ],
        ),
      ),
    );
  }
}
