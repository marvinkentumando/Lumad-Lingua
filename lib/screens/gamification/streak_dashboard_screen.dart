import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:confetti/confetti.dart';

import '../../utils/audio_helper.dart';
import '../../utils/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/brand_filter_chip.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/gamification/day_7_mystery_chest_dialog.dart';
import '../../widgets/gamification/lottie_streak_flame_widget.dart';
import '../../providers/localization_provider.dart';
import '../../utils/app_localizations.dart';

class StreakDashboardScreen extends ConsumerStatefulWidget {
  final ScrollController? scrollController;

  const StreakDashboardScreen({super.key, this.scrollController});

  static void show(BuildContext context) {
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
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scrollController) => ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.modal),
          ),
          child: StreakDashboardScreen(scrollController: scrollController),
        ),
      ),
    );
  }

  @override
  ConsumerState<StreakDashboardScreen> createState() =>
      _StreakDashboardScreenState();
}

class _StreakDashboardScreenState extends ConsumerState<StreakDashboardScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late ConfettiController _flameConfettiController;
  DateTime _selectedMonth = DateTime.now();
  bool _shieldEquipped = true;
  String _selectedTab = 'Overview';

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _flameConfettiController = ConfettiController(
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _flameConfettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final langCode = ref.watch(localizationProvider);
    final user = ref.watch(authStateProvider).value;
    final streak = ref.watch(
      authStateProvider.select((val) => val.value?.streakDays ?? 0),
    );
    final longestStreak = ref.watch(
      authStateProvider.select((val) => val.value?.longestStreak ?? streak),
    );
    final inventory = ref.watch(
      authStateProvider.select((val) => val.value?.inventory ?? []),
    );
    final streakFreezesCount = ref.watch(
      authStateProvider.select((val) => val.value?.streakFreezes ?? 0),
    );
    final lastStreakFreezeUsed = ref.watch(
      authStateProvider.select((val) => val.value?.lastStreakFreezeUsed),
    );

    // Flame Tier determination
    String flameTier = RegionalStrings.get(langCode, 'newSpark');
    if (streak >= 100) {
      flameTier = RegionalStrings.get(langCode, 'lumadFlame100');
    } else if (streak >= 50) {
      flameTier = RegionalStrings.get(langCode, 'sacredFire50');
    } else if (streak >= 30) {
      flameTier = RegionalStrings.get(langCode, 'ancestralTorch30');
    } else if (streak >= 14) {
      flameTier = RegionalStrings.get(langCode, 'blaze14');
    } else if (streak >= 7) {
      flameTier = RegionalStrings.get(langCode, 'flame7');
    } else if (streak >= 3) {
      flameTier = RegionalStrings.get(langCode, 'spark3');
    }

    final tabs = [
      RegionalStrings.get(langCode, 'overview'),
      RegionalStrings.get(langCode, 'calendarLog'),
      RegionalStrings.get(langCode, 'milestones'),
    ];

    return Scaffold(
      body: Stack(
        children: [
          LumadBackground(
            child: SafeArea(
              child: SingleChildScrollView(
                controller: widget.scrollController,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.subtitleColor(context).withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // 1. Interactive Flame Dial Hero Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFFFD54F),
                            AppColors.gold500,
                            Color(0xFFFFA000),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        border: Border.all(color: AppColors.gold700, width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFC78C00),
                            offset: Offset(0, 5),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.forest900.withValues(
                                      alpha: 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.forest900.withValues(
                                        alpha: 0.3,
                                      ),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Text(
                                    flameTier,
                                    style: AppTypography.labelBold.copyWith(
                                      color: AppColors.forest900,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '$streak ${streak == 1 ? 'Day' : 'Days'}',
                                  style: AppTypography.displayNumber.copyWith(
                                    color: AppColors.forest900,
                                    fontSize: 36,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Personal Best: $longestStreak Days Consecutive',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.forest900,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),

                          // Touch-responsive Flame Ring Medallion
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.heavyImpact();
                              _flameConfettiController.play();
                              try {
                                AudioHelper.playAudio(
                                  'https://cdn.pixabay.com/download/audio/2022/03/15/audio_c352a926dc.mp3?filename=campfire-crackle-10884.mp3',
                                );
                              } catch (_) {}
                              ScaffoldMessenger.of(context)
                                  .hideCurrentSnackBar();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Crackle! Streak fire burning bright ($streak days)! 🔥',
                                  ),
                                  duration: const Duration(
                                    seconds: 1,
                                    milliseconds: 500,
                                  ),
                                  backgroundColor: AppColors.terracotta,
                                ),
                              );
                            },
                            child: AnimatedBuilder(
                              animation: _pulseAnimation,
                              builder: (context, child) {
                                return Transform.scale(
                                  scale: streak > 0
                                      ? _pulseAnimation.value
                                      : 1.0,
                                  child: Container(
                                    width: 82,
                                    height: 82,
                                    decoration: BoxDecoration(
                                      color: AppColors.forest900.withValues(
                                        alpha: 0.12,
                                      ),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.forest900.withValues(
                                          alpha: 0.3,
                                        ),
                                        width: 2,
                                      ),
                                      boxShadow: [
                                        if (streak > 0)
                                          BoxShadow(
                                            color: AppColors.terracotta
                                                .withValues(alpha: 0.5),
                                            blurRadius: 12,
                                            spreadRadius: 2,
                                          ),
                                      ],
                                    ),
                                    child: Center(
                                      child: LottieStreakFlameWidget(
                                        streakDays: streak,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // 2. Tab Filter Switcher
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: tabs.asMap().entries.map((entry) {
                          final index = entry.key;
                          final tab = entry.value;
                          final internalKey = index == 0
                              ? 'Overview'
                              : (index == 1 ? 'Calendar Log' : 'Milestones');
                          final isSelected = _selectedTab == internalKey;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: BrandFilterChip(
                              label: tab,
                              isSelected: isSelected,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedTab = internalKey);
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // 3. Tab Content Switcher
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _buildTabContent(
                        context,
                        streak: streak,
                        inventory: inventory,
                        streakFreezesCount:
                            user?.streakFreezes ?? streakFreezesCount,
                        lastStreakFreezeUsed: lastStreakFreezeUsed,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Particle Layer
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _flameConfettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                AppColors.gold500,
                AppColors.terracotta,
                Colors.orange,
                Colors.amber,
                Colors.redAccent,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabContent(
    BuildContext context, {
    required int streak,
    required List<String> inventory,
    required int streakFreezesCount,
    required DateTime? lastStreakFreezeUsed,
  }) {
    switch (_selectedTab) {
      case 'Calendar Log':
        return _buildCalendarTab(
          context,
          streak: streak,
          lastStreakFreezeUsed: lastStreakFreezeUsed,
        );
      case 'Milestones':
        return _buildMilestonesTab(
          context,
          streak: streak,
          inventory: inventory,
        );
      case 'Overview':
      default:
        return _buildOverviewTab(
          context,
          streak: streak,
          inventory: inventory,
          streakFreezesCount: streakFreezesCount,
        );
    }
  }

  // --- TAB 1: OVERVIEW (Interactive Medallion Grid & Weekly Pills) ---
  Widget _buildOverviewTab(
    BuildContext context, {
    required int streak,
    required List<String> inventory,
    required int streakFreezesCount,
  }) {
    final user = ref.watch(authStateProvider).value;
    final hasThemePass =
        user != null && user.inventory.contains('custom_theme_pass');
    final isCustomActive = hasThemePass && ref.watch(customThemeAccentProvider);

    final cardGradient = LinearGradient(
      colors: isCustomActive
          ? [
              const Color(0xFF7A1429),
              const Color(0xFFA91D3A),
              const Color(0xFF380912),
            ]
          : [
              const Color(0xFF2E5A36),
              AppColors.forest500,
              const Color(0xFF142917),
            ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
    final cardBorder = Border.all(
      color: isCustomActive ? const Color(0xFF5C0E1E) : AppColors.forest700,
      width: 1.0,
    );

    final isChestClaimed = inventory.contains('day_7_chest_claimed');
    final canClaimChest = streak >= 7 && !isChestClaimed;

    return Column(
      key: const ValueKey('tab_overview'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // This Week's Tactile Activity Pills
        BrandCard(
          backgroundColor: AppColors.forest800,
          border: Border.all(color: AppColors.forest700),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This Week\'s Practice',
                style: AppTypography.h3.copyWith(color: Colors.white),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                    .asMap()
                    .entries
                    .map((entry) {
                      final index = entry.key;
                      final dayName = entry.value;
                      final dayLetter = dayName[0];
                      final dayWeekday = index + 1;
                      final now = DateTime.now();
                      final todayWeekday = now.weekday;

                      final isPastOrToday = dayWeekday <= todayWeekday;
                      final daysDifferenceFromToday = todayWeekday - dayWeekday;
                      final isActive =
                          isPastOrToday &&
                          daysDifferenceFromToday >= 0 &&
                          daysDifferenceFromToday < (streak == 0 ? 0 : streak);

                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isActive
                                    ? '$dayName completed! Daily streak active 🔥'
                                    : (isPastOrToday
                                          ? '$dayName missed practice.'
                                          : '$dayName upcoming practice.'),
                              ),
                              duration: const Duration(seconds: 1),
                              backgroundColor: isActive
                                  ? AppColors.semanticGreen
                                  : AppColors.forest700,
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? AppColors.gold500
                                        : AppColors.forest700,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isActive
                                          ? AppColors.gold700
                                          : AppColors.forest500,
                                      width: 2,
                                    ),
                                    boxShadow: isActive
                                        ? const [
                                            BoxShadow(
                                              color: Color(0xFFB88500),
                                              offset: Offset(0, 3),
                                              blurRadius: 0,
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Center(
                                    child: Icon(
                                      isActive
                                          ? Icons.check_rounded
                                          : Icons.remove_rounded,
                                      color: isActive
                                          ? AppColors.forest900
                                          : AppColors.creamText3,
                                      size: 20,
                                    ),
                                  ),
                                )
                                .animate(target: isActive ? 1 : 0)
                                .scale(
                                  begin: const Offset(0.9, 0.9),
                                  end: const Offset(1.05, 1.05),
                                  duration: 250.ms,
                                ),
                            const SizedBox(height: 6),
                            Text(
                              dayLetter,
                              style: AppTypography.labelBold.copyWith(
                                color: isActive
                                    ? AppColors.gold400
                                    : AppColors.creamBorder,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    })
                    .toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Streak Rescue Mission Card (Shown when streak == 0)
        if (streak == 0) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFD32F2F),
                  Color(0xFFC62828),
                  Color(0xFFB71C1C),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: const Color(0xFFE57373), width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF7F0000),
                  offset: Offset(0, 4),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.forest900,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.redAccent, width: 2),
                  ),
                  child: const Text('🚨', style: TextStyle(fontSize: 24)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Streak Rescue Mission!',
                    style: AppTypography.h3.copyWith(
                      color: Colors.white,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                BrandButton(
                  text: 'Resurrect',
                  type: BrandButtonType.gold,
                  onPressed: () => _showRevivalQuizDialog(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // 2-Column Action Medallions Grid (Mystery Chest & Freeze Shield)
        Row(
          children: [
            // Left Medallion Tile: Mystery Chest
            Expanded(
              child: GestureDetector(
                onTap: isChestClaimed || !canClaimChest
                    ? null
                    : () => showDay7MysteryChestDialog(context, ref),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFFFD54F),
                        AppColors.gold500,
                        Color(0xFFFFA000),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.gold700, width: 1.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFFC78C00),
                        offset: Offset(0, 3),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.forest900.withValues(
                                alpha: 0.15,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: const Text(
                              '🎁',
                              style: TextStyle(fontSize: 22),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.forest900.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(
                                AppRadius.chip,
                              ),
                            ),
                            child: Text(
                              isChestClaimed
                                  ? 'Claimed'
                                  : (canClaimChest ? 'Open!' : '$streak/7'),
                              style: AppTypography.labelBold.copyWith(
                                color: AppColors.forest900,
                                fontSize: 9,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Day 7 Chest',
                        style: AppTypography.h3.copyWith(
                          color: AppColors.forest900,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        canClaimChest ? 'Tap to Open 🎁' : 'Reach Day 7',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.forest800,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ).animate().scale(duration: 200.ms, curve: Curves.easeOutBack),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),

            // Right Medallion Tile: Streak Freeze Shield
            Expanded(
              child: GestureDetector(
                onTap: () => _showStreakFreezeManagementModal(
                  context,
                  ref,
                  streakFreezesCount,
                ),
                child: Container(
                  height: 112,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: cardGradient,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: cardBorder,
                    boxShadow: [
                      BoxShadow(
                        color: isCustomActive
                            ? const Color(0xFF1E0308)
                            : const Color(0xFF0A140B),
                        offset: const Offset(0, 4),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.gold500.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.ac_unit_rounded,
                              color: AppColors.gold400,
                              size: 22,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.gold500.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(
                                AppRadius.chip,
                              ),
                            ),
                            child: Text(
                              '$streakFreezesCount Shields',
                              style: AppTypography.labelBold.copyWith(
                                color: AppColors.gold400,
                                fontSize: 9,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Freeze Shield',
                        style: AppTypography.h3.copyWith(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'Tap to Manage 🧊',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.creamBorder,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ).animate().scale(duration: 200.ms, curve: Curves.easeOutBack),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --- TAB 2: CALENDAR LOG ---
  Widget _buildCalendarTab(
    BuildContext context, {
    required int streak,
    required DateTime? lastStreakFreezeUsed,
  }) {
    final displayMonth = _selectedMonth;
    final daysInMonth = DateTime(
      displayMonth.year,
      displayMonth.month + 1,
      0,
    ).day;
    final firstDayOfWeek = DateTime(
      displayMonth.year,
      displayMonth.month,
      1,
    ).weekday;
    final now = DateTime.now();

    final isCurrentOrFutureMonth =
        (displayMonth.year > now.year) ||
        (displayMonth.year == now.year && displayMonth.month >= now.month);

    return Column(
      key: const ValueKey('tab_calendar'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BrandCard(
          backgroundColor: AppColors.forest800,
          border: Border.all(color: AppColors.forest700),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, color: Colors.white),
                    onPressed: () {
                      setState(() {
                        _selectedMonth = DateTime(
                          _selectedMonth.year,
                          _selectedMonth.month - 1,
                          1,
                        );
                      });
                    },
                  ),
                  Text(
                    '${_getMonthName(_selectedMonth.month)} ${_selectedMonth.year}',
                    style: AppTypography.h3.copyWith(color: Colors.white),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.chevron_right,
                      color: isCurrentOrFutureMonth
                          ? Colors.white30
                          : Colors.white,
                    ),
                    onPressed: isCurrentOrFutureMonth
                        ? null
                        : () {
                            setState(() {
                              _selectedMonth = DateTime(
                                _selectedMonth.year,
                                _selectedMonth.month + 1,
                                1,
                              );
                            });
                          },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                    .map(
                      (d) => Text(
                        d,
                        style: AppTypography.labelBold.copyWith(
                          color: AppColors.creamBorder,
                          fontSize: 11,
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: daysInMonth + firstDayOfWeek - 1,
                itemBuilder: (context, index) {
                  if (index < firstDayOfWeek - 1) {
                    return const SizedBox.shrink();
                  }
                  final dayNum = index - (firstDayOfWeek - 2);
                  final date = DateTime(
                    displayMonth.year,
                    displayMonth.month,
                    dayNum,
                  );
                  final todayDate = DateTime(now.year, now.month, now.day);

                  final daysDifference = todayDate.difference(date).inDays;
                  final isPastOrToday = !date.isAfter(todayDate);
                  final isActive =
                      isPastOrToday &&
                      daysDifference >= 0 &&
                      daysDifference < (streak == 0 ? 0 : streak);

                  final isFreezeDateMatch =
                      lastStreakFreezeUsed != null &&
                      date.year == lastStreakFreezeUsed.year &&
                      date.month == lastStreakFreezeUsed.month &&
                      date.day == lastStreakFreezeUsed.day;

                  final isFrozenDay =
                      isFreezeDateMatch ||
                      (isPastOrToday &&
                          !isActive &&
                          daysDifference == streak &&
                          streak > 0);

                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      _showDayInspectorDialog(
                        context,
                        dayNum,
                        isActive,
                        isFrozenDay,
                        isPastOrToday,
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.gold500
                            : (isFrozenDay
                                  ? const Color(0xFF0288D1)
                                  : (isPastOrToday
                                        ? AppColors.forest700
                                        : AppColors.forest900)),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isActive
                              ? AppColors.gold700
                              : (isFrozenDay
                                    ? const Color(0xFF81D4FA)
                                    : AppColors.forest500),
                          width: 2,
                        ),
                        boxShadow: (isActive || isFrozenDay)
                            ? [
                                BoxShadow(
                                  color: isActive
                                      ? const Color(0xFFB88500)
                                      : const Color(0xFF01579B),
                                  offset: const Offset(0, 3),
                                  blurRadius: 0,
                                ),
                              ]
                            : null,
                      ),
                      child: Center(
                        child: isFrozenDay
                            ? const Text('🧊', style: TextStyle(fontSize: 14))
                            : Text(
                                '$dayNum',
                                style: AppTypography.caption.copyWith(
                                  color: isActive
                                      ? AppColors.forest900
                                      : (isPastOrToday
                                            ? Colors.white
                                            : AppColors.creamText3),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildLegendItem(AppColors.gold500, 'Active Practice'),
                  _buildLegendItem(const Color(0xFF0288D1), 'Streak Freeze 🧊'),
                  _buildLegendItem(AppColors.forest700, 'Missed / Rest'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: AppColors.creamBorder,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  // --- TAB 3: VISUAL CONNECTED MILESTONE SKILL TREE ---
  Widget _buildMilestonesTab(
    BuildContext context, {
    required int streak,
    required List<String> inventory,
  }) {
    final user = ref.watch(authStateProvider).value;
    final hasThemePass =
        user != null && user.inventory.contains('custom_theme_pass');
    final isCustomActive = hasThemePass && ref.watch(customThemeAccentProvider);

    final cardGradient = LinearGradient(
      colors: isCustomActive
          ? [
              const Color(0xFF7A1429),
              const Color(0xFFA91D3A),
              const Color(0xFF380912),
            ]
          : [
              const Color(0xFF2E5A36),
              AppColors.forest500,
              const Color(0xFF142917),
            ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
    final cardBorder = Border.all(
      color: isCustomActive ? const Color(0xFF5C0E1E) : AppColors.forest700,
      width: 1.0,
    );
    final cardShadow = BoxShadow(
      color: isCustomActive ? const Color(0xFF1E0308) : const Color(0xFF0A140B),
      offset: const Offset(0, 5),
      blurRadius: 0,
    );

    final milestones = [
      {
        'target': 3,
        'title': '3-Day Spark',
        'icon': '🔥',
        'crystals': 25,
        'desc': 'Ignite your daily Lumad streak fire. Reward: 25 Crystals!',
      },
      {
        'target': 7,
        'title': '7-Day Flame',
        'icon': '🌟',
        'crystals': 50,
        'desc': 'A full week of dedication! Unlocks the Day 7 Mystery Chest. Reward: 50 Crystals!',
      },
      {
        'target': 14,
        'title': '14-Day Blaze',
        'icon': '⚡',
        'crystals': 100,
        'desc': 'Two weeks strong! Unwavering commitment to learning. Reward: 100 Crystals!',
      },
      {
        'target': 30,
        'title': '30-Day Torch',
        'icon': '🌋',
        'crystals': 250,
        'desc': 'The ultimate ancestral torch! 30 days of linguistic mastery. Reward: 250 Crystals!',
      },
      {
        'target': 50,
        'title': '50-Day Fire',
        'icon': '👑',
        'crystals': 500,
        'desc': '50 days of tribal mastery! Sacred fire burns eternally. Reward: 500 Crystals!',
      },
      {
        'target': 100,
        'title': '100-Day Lumad',
        'icon': '☀️',
        'crystals': 1000,
        'desc': '100 days of legendary dedication! Lumad Master badge. Reward: 1000 Crystals!',
      },
    ];

    return Column(
      key: const ValueKey('tab_milestones'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Streak Milestone Tree', style: AppTypography.h3),
        const SizedBox(height: 4),
        Text(
          'Tap any milestone emblem on the path to claim crystal bonuses!',
          style: AppTypography.caption.copyWith(
            color: AppColors.subtitleColor(context),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: milestones.length,
          itemBuilder: (context, index) {
            final m = milestones[index];
            final targetDays = m['target'] as int;
            final title = m['title'] as String;
            final icon = m['icon'] as String;
            final crystals = m['crystals'] as int;
            final desc = m['desc'] as String;

            final isUnlocked = streak >= targetDays;
            final isClaimed = inventory.contains(
              'milestone_claimed_$targetDays',
            );
            final isLast = index == milestones.length - 1;

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Left Column: Connected Visual Node Path Line (Behind Circles)
                  SizedBox(
                    width: 50,
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        // Continuous Straight Connecting Path Line
                        if (!isLast)
                          Positioned(
                            top: 24,
                            bottom: 0,
                            child: Container(
                              width: 3,
                              decoration: BoxDecoration(
                                color: isUnlocked
                                    ? AppColors.gold500
                                    : AppColors.forest700,
                              ),
                            ),
                          ),

                        // Circle Emblem Node (Renders in front of line)
                        GestureDetector(
                              onTap: () => _showMilestoneDetails(
                                context,
                                title,
                                targetDays,
                                streak,
                                crystals,
                                icon,
                                desc,
                                inventory,
                              ),
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: isUnlocked
                                      ? AppColors.gold500
                                      : AppColors.forest800,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isClaimed
                                        ? AppColors.semanticGreen
                                        : (isUnlocked
                                              ? AppColors.gold700
                                              : AppColors.forest500),
                                    width: 2.5,
                                  ),
                                  boxShadow: [
                                    if (isUnlocked)
                                      BoxShadow(
                                        color: AppColors.gold500.withValues(
                                          alpha: 0.5,
                                        ),
                                        blurRadius: 10,
                                        spreadRadius: 1,
                                      ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    icon,
                                    style: TextStyle(
                                      fontSize: isUnlocked ? 24 : 20,
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .animate(target: isUnlocked ? 1 : 0)
                            .shimmer(duration: 1800.ms, color: Colors.white70),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),

                  // Tile Card
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: GestureDetector(
                        onTap: () => _showMilestoneDetails(
                          context,
                          title,
                          targetDays,
                          streak,
                          crystals,
                          icon,
                          desc,
                          inventory,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: cardGradient,
                            borderRadius: BorderRadius.circular(AppRadius.card),
                            border: cardBorder,
                            boxShadow: [cardShadow],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: AppTypography.labelBold.copyWith(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isClaimed
                                          ? 'Claimed Reward 🎁'
                                          : '+$crystals Crystals Bonus 💎',
                                      style: AppTypography.caption.copyWith(
                                        color: isClaimed
                                            ? AppColors.semanticGreen
                                            : AppColors.gold400,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      (isClaimed
                                              ? AppColors.semanticGreen
                                              : (isUnlocked
                                                    ? AppColors.gold500
                                                    : AppColors.forest700))
                                          .withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.chip,
                                  ),
                                  border: Border.all(
                                    color: isClaimed
                                        ? AppColors.semanticGreen
                                        : (isUnlocked
                                              ? AppColors.gold500
                                              : AppColors.forest500),
                                    width: 1,
                                  ),
                                ),
                                child: Text(
                                  isClaimed
                                      ? 'CLAIMED 🎁'
                                      : (isUnlocked
                                            ? 'CLAIM 💎'
                                            : '$streak/$targetDays Days'),
                                  style: AppTypography.labelBold.copyWith(
                                    color: isClaimed
                                        ? AppColors.semanticGreen
                                        : (isUnlocked
                                              ? AppColors.gold400
                                              : AppColors.creamText3),
                                    fontSize: 9,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  void _showStreakFreezeManagementModal(
    BuildContext context,
    WidgetRef ref,
    int freezesCount,
  ) {
    HapticFeedback.mediumImpact();

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.forest800,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.modal),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Text('🧊', style: TextStyle(fontSize: 28)),
                          const SizedBox(width: 8),
                          Text(
                            'Streak Freeze Inventory',
                            style: AppTypography.h2.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Stocked Protections: $freezesCount Available. Equipping shields automatically saves your streak if you miss a day of practice.',
                    style: AppTypography.body.copyWith(
                      color: AppColors.creamBorder,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.forest700,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.gold500, width: 1.5),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Shield Defense Status',
                              style: AppTypography.labelBold.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _shieldEquipped ? 'Active & Armed' : 'Disarmed',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.creamBorder,
                              ),
                            ),
                          ],
                        ),
                        Switch(
                          value: _shieldEquipped,
                          activeThumbColor: AppColors.gold500,
                          onChanged: (val) {
                            HapticFeedback.selectionClick();
                            setState(() => _shieldEquipped = val);
                            setStateModal(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  BrandButton(
                    text: 'Gift to Friend',
                    type: BrandButtonType.gold,
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _showGiftFreezeDialog(context, ref, freezesCount);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showGiftFreezeDialog(
    BuildContext context,
    WidgetRef ref,
    int freezesCount,
  ) {
    if (freezesCount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'No Streak Freezes available to gift! Buy some in the shop.',
          ),
          action: SnackBarAction(
            label: 'Shop',
            textColor: AppColors.gold400,
            onPressed: () => context.push('/shop'),
          ),
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    final friends = [
      'Apu Datu (Clan Leader)',
      'Inday Lumad (Peer)',
      'Datu Mamphay (Apprentice)',
    ];

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.forest800,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          title: Text(
            '🎁 Gift Streak Freeze',
            style: AppTypography.h3.copyWith(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select a friend from your tribe to gift 1 Streak Freeze:',
                style: AppTypography.body.copyWith(
                  color: AppColors.creamBorder,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ...friends.map(
                (friend) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: InkWell(
                    onTap: () async {
                      HapticFeedback.heavyImpact();
                      _flameConfettiController.play();
                      Navigator.of(dialogContext).pop();

                      final messenger = ScaffoldMessenger.of(context);
                      await ref
                          .read(authStateProvider.notifier)
                          .useStreakFreeze();
                      if (!mounted) return;

                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            '🎁 Successfully gifted 1 Streak Freeze to $friend!',
                          ),
                          backgroundColor: AppColors.semanticGreen,
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.forest700,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.gold500, width: 1),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            friend,
                            style: AppTypography.labelBold.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const Text(
                            'Send 🧊',
                            style: TextStyle(color: AppColors.gold400),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(color: AppColors.creamBorder),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showMilestoneDetails(
    BuildContext context,
    String title,
    int targetDays,
    int currentStreak,
    int rewardCrystals,
    String icon,
    String description,
    List<String> inventory,
  ) {
    HapticFeedback.mediumImpact();
    _flameConfettiController.play();

    final isUnlocked = currentStreak >= targetDays;
    final isClaimed = inventory.contains('milestone_claimed_$targetDays');

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.forest800,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.modal),
        ),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: isUnlocked ? AppColors.gold500 : AppColors.forest700,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isUnlocked ? AppColors.gold400 : AppColors.forest500,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Text(icon, style: const TextStyle(fontSize: 32)),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                title,
                style: AppTypography.h2.copyWith(color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isUnlocked
                      ? AppColors.semanticGreen.withValues(alpha: 0.2)
                      : AppColors.forest700,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isClaimed
                      ? 'CLAIMED 🎁'
                      : (isUnlocked
                            ? 'UNLOCKED! READY TO CLAIM'
                            : 'LOCKED ($currentStreak/$targetDays Days)'),
                  style: AppTypography.labelBold.copyWith(
                    color: isUnlocked
                        ? AppColors.semanticGreen
                        : AppColors.creamBorder,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                description,
                style: AppTypography.body.copyWith(
                  color: AppColors.creamBorder,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              BrandButton(
                text: isClaimed
                    ? 'Claimed 🎁'
                    : (isUnlocked
                          ? 'Claim $rewardCrystals Crystals 💎'
                          : 'Keep Practicing'),
                type: isUnlocked && !isClaimed
                    ? BrandButtonType.gold
                    : BrandButtonType.primary,
                onPressed: isUnlocked && !isClaimed
                    ? () {
                        Navigator.of(sheetContext).pop();
                        final authNotifier = ref.read(
                          authStateProvider.notifier,
                        );
                        final currentUser = ref.read(authStateProvider).value;
                        if (currentUser != null) {
                          final updatedInv = List<String>.from(
                            currentUser.inventory,
                          )..add('milestone_claimed_$targetDays');
                          authNotifier.updateUser(
                            currentUser.copyWith(
                              crystals: currentUser.crystals + rewardCrystals,
                              inventory: updatedInv,
                            ),
                          );
                        }
                        HapticFeedback.heavyImpact();
                        _flameConfettiController.play();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '🎉 Claimed $rewardCrystals Crystals for $title!',
                            ),
                            backgroundColor: AppColors.semanticGreen,
                          ),
                        );
                      }
                    : () => Navigator.of(sheetContext).pop(),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        );
      },
    );
  }

  void _showRevivalQuizDialog(BuildContext context, WidgetRef ref) {
    HapticFeedback.mediumImpact();

    final quizQuestions = [
      {
        'question': 'What is the traditional Lumad Higaonon/Manobo greeting for "Good day"?',
        'options': ['Madyaw na allaw', 'Salamat gid', 'Magandang umaga'],
        'correctIndex': 0,
      },
      {
        'question':
            'In Mansaka & Lumad vocabulary, what does the word "Kaan" mean?',
        'options': ['Dance', 'Eat', 'Water'],
        'correctIndex': 1,
      },
      {
        'question': 'Which Lumad term represents a sacred peace pact or tribal agreement?',
        'options': ['Tampuda / Pakang', 'Singkil', 'Agung'],
        'correctIndex': 0,
      },
      {
        'question': 'What title is traditionally given to a respected Lumad community elder?',
        'options': ['Datu / Bae', 'Sultan', 'Rajah'],
        'correctIndex': 0,
      },
    ];

    final randomQuestion =
        quizQuestions[Random().nextInt(quizQuestions.length)];
    int selectedOption = -1;
    bool answeredCorrectly = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return AlertDialog(
              backgroundColor: AppColors.forest800,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              title: Row(
                children: [
                  const Text('⚡', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Streak Revival Boss Quiz',
                      style: AppTypography.h3.copyWith(color: Colors.white),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Answer correctly to resurrect your streak and reclaim your progress!',
                    style: AppTypography.body.copyWith(
                      color: AppColors.creamBorder,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.forest900,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.gold500, width: 1),
                    ),
                    child: Text(
                      'Q: ${randomQuestion['question']}',
                      style: AppTypography.labelBold.copyWith(
                        color: AppColors.gold400,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ...(randomQuestion['options'] as List<String>)
                      .asMap()
                      .entries
                      .map((entry) {
                        final index = entry.key;
                        final text = entry.value;
                        final isSelected = selectedOption == index;
                        final isCorrect =
                            index == randomQuestion['correctIndex'];

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setStateModal(() {
                                selectedOption = index;
                                answeredCorrectly = isCorrect;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? (answeredCorrectly
                                          ? AppColors.semanticGreen.withValues(
                                              alpha: 0.3,
                                            )
                                          : Colors.red.withValues(alpha: 0.3))
                                    : AppColors.forest700,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected
                                      ? (answeredCorrectly
                                            ? AppColors.semanticGreen
                                            : Colors.red)
                                      : AppColors.forest500,
                                  width: 2,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isSelected
                                        ? (answeredCorrectly
                                              ? Icons.check_circle
                                              : Icons.cancel)
                                        : Icons.circle_outlined,
                                    color: isSelected
                                        ? (answeredCorrectly
                                              ? AppColors.semanticGreen
                                              : Colors.red)
                                        : AppColors.creamBorder,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    text,
                                    style: AppTypography.body.copyWith(
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: AppColors.creamBorder),
                  ),
                ),
                BrandButton(
                  text: 'Submit Answer',
                  type: BrandButtonType.gold,
                  onPressed: selectedOption == -1
                      ? null
                      : () {
                          Navigator.of(dialogContext).pop();
                          if (answeredCorrectly) {
                            HapticFeedback.heavyImpact();
                            _flameConfettiController.play();

                            final authNotifier = ref.read(
                              authStateProvider.notifier,
                            );
                            final currentUser = ref
                                .read(authStateProvider)
                                .value;
                            if (currentUser != null) {
                              final restoredStreak =
                                  currentUser.longestStreak > 0
                                  ? currentUser.longestStreak
                                  : 7;
                              authNotifier.updateUser(
                                currentUser.copyWith(
                                  streakDays: restoredStreak,
                                ),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Streak Resurrected to $restoredStreak Days! Fire is burning again! 🔥',
                                  ),
                                  backgroundColor: AppColors.semanticGreen,
                                ),
                              );
                            }
                          } else {
                            HapticFeedback.vibrate();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Incorrect! Complete a lesson to reignite your streak.',
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showDayInspectorDialog(
    BuildContext context,
    int dayNum,
    bool isActive,
    bool isFrozenDay,
    bool isPastOrToday,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.forest800,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        title: Row(
          children: [
            Icon(
              isFrozenDay
                  ? Icons.ac_unit_rounded
                  : Icons.calendar_today_rounded,
              color: isFrozenDay ? const Color(0xFF81D4FA) : AppColors.gold500,
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              'Day $dayNum Status',
              style: AppTypography.h3.copyWith(color: Colors.white),
            ),
          ],
        ),
        content: Text(
          isActive
              ? '✅ Completed practice on Day $dayNum! Streak flame is burning strong.'
              : (isFrozenDay
                    ? '🧊 Streak Freeze used on Day $dayNum! Your active shield absorbed the missed practice and protected your streak.'
                    : (isPastOrToday
                          ? 'No practice recorded on Day $dayNum.'
                          : '🔒 Upcoming study day. Keep your future momentum going!')),
          style: AppTypography.body.copyWith(color: AppColors.creamBorder),
        ),
        actions: [
          BrandButton(
            text: 'Close',
            type: BrandButtonType.primary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }
}
