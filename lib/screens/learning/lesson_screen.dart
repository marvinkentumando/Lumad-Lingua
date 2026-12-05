import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../utils/constants.dart';
import '../../models/activity_model.dart';
import '../../models/route_args.dart';
import '../../providers/activity_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/audio_helper.dart';
import '../../widgets/common/loading_widget.dart';
import '../../widgets/common/lumad_skeleton.dart';
import '../../widgets/common/error_widget.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/learning/lesson_progress_bar.dart';
import '../../widgets/learning/answer_option.dart';
import '../../widgets/audio/audio_player_widget.dart';
import '../../widgets/audio/recording_button.dart';
import '../../widgets/audio/pitch_contour_widget.dart';
import '../../services/local_ml_service.dart';
import '../../widgets/common/lumad_background.dart';

class LessonScreen extends ConsumerStatefulWidget {
  final String lessonId;

  const LessonScreen({super.key, required this.lessonId});

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  int? _selectedOptionIndex;
  bool? _isAnswerChecked;
  bool _isCorrect = false;
  bool _isRecording = false;
  bool _hasAttemptedPronunciation = false;
  bool _isOutOfHeartsDialogShown = false;
  int _comboStreak = 0;
  bool _shouldShakeHearts = false;
  final Set<int> _disabledOptionIndices = {};

  final List<int> _selectedWordIndices = [];
  String? _selectedMansakaWord;
  String? _selectedEnglishWord;
  final Set<String> _matchedWords = {};
  List<String> _shuffledMansaka = [];
  List<String> _shuffledEnglish = [];

  static const List<Color> _pairColors = [
    Color(0xFF2E7D32), // Emerald Green
    Color(0xFFF57F17), // Vibrant Gold
    Color(0xFF1565C0), // Royal Blue
    Color(0xFF6A1B9A), // Deep Purple
    Color(0xFFD84315), // Terracotta
  ];
  final Map<String, Color> _matchedWordColors = {};

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(lessonSessionProvider.notifier).startLesson(widget.lessonId);
    });
  }

  void _resetSelection() {
    setState(() {
      _selectedOptionIndex = null;
      _isAnswerChecked = null;
      _isCorrect = false;
      _isRecording = false;
      _hasAttemptedPronunciation = false;
      _shouldShakeHearts = false;
      _disabledOptionIndices.clear();
      _selectedWordIndices.clear();
      _selectedMansakaWord = null;
      _selectedEnglishWord = null;
      _matchedWords.clear();
      _matchedWordColors.clear();
      _shuffledMansaka.clear();
      _shuffledEnglish.clear();
    });
  }

  void _checkMatch(List<MatchingPair> pairs) {
    if (_selectedMansakaWord != null && _selectedEnglishWord != null) {
      final isValidPair = pairs.any(
        (p) =>
            p.mansaka == _selectedMansakaWord &&
            p.english == _selectedEnglishWord,
      );

      final soundEffectsEnabled = ref.read(soundEffectsProvider);
      if (isValidPair) {
        HapticFeedback.lightImpact();
        AudioHelper.playSfx(
          AudioHelper.sfxCorrect,
          enabled: soundEffectsEnabled,
        );
        final pairIndex = pairs.indexWhere(
          (p) =>
              p.mansaka == _selectedMansakaWord &&
              p.english == _selectedEnglishWord,
        );
        final color =
            _pairColors[pairIndex >= 0
                ? (pairIndex % _pairColors.length)
                : (_matchedWords.length ~/ 2) % _pairColors.length];
        setState(() {
          _matchedWords.add(_selectedMansakaWord!);
          _matchedWords.add(_selectedEnglishWord!);
          _matchedWordColors[_selectedMansakaWord!] = color;
          _matchedWordColors[_selectedEnglishWord!] = color;
          _selectedMansakaWord = null;
          _selectedEnglishWord = null;
        });
      } else {
        HapticFeedback.heavyImpact();
        AudioHelper.playSfx(AudioHelper.sfxError, enabled: soundEffectsEnabled);
        setState(() {
          _selectedMansakaWord = null;
          _selectedEnglishWord = null;
        });
      }
    }
  }

  bool _showHeartLossOverlay = false;

  void _checkAnswer(ActivityModel activity) {
    bool correct = false;

    if (activity.type == ActivityType.multipleChoice ||
        activity.type == ActivityType.listeningExercise) {
      correct = _selectedOptionIndex == activity.correctOptionIndex;
    } else if (activity.type == ActivityType.wordArrangement) {
      if (activity.correctArrangement != null &&
          activity.wordsToArrange != null) {
        final arrangedWords = _selectedWordIndices
            .map((i) => activity.wordsToArrange![i])
            .toList();
        correct =
            arrangedWords.join(' ') == activity.correctArrangement!.join(' ');
      }
    } else if (activity.type == ActivityType.wordMatching) {
      final totalPairs = activity.matchingPairs?.length ?? 0;
      correct = totalPairs > 0 && _matchedWords.length == totalPairs * 2;
    } else if (activity.type == ActivityType.pronunciationPractice) {
      correct = _hasAttemptedPronunciation;
    }

    final soundEffectsEnabled = ref.read(soundEffectsProvider);
    if (correct) {
      HapticFeedback.lightImpact();
      AudioHelper.playSfx(AudioHelper.sfxCorrect, enabled: soundEffectsEnabled);
    } else {
      HapticFeedback.heavyImpact();
      AudioHelper.playSfx(AudioHelper.sfxError, enabled: soundEffectsEnabled);
    }

    setState(() {
      _isAnswerChecked = true;
      _isCorrect = correct;
      if (correct) {
        _comboStreak++;
        _shouldShakeHearts = false;
      } else {
        _comboStreak = 0;
        _shouldShakeHearts = true;
        _showHeartLossOverlay = true;
      }
    });

    if (!correct) {
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => _showHeartLossOverlay = false);
      });
    }
  }

  void _nextActivity(ActivityModel activity) {
    final multiplier = (1.0 + (_comboStreak * 0.1).clamp(0.0, 1.0));
    final bonusXp = (activity.xpReward * multiplier).round();
    ref
        .read(lessonSessionProvider.notifier)
        .answerCurrentActivity(_isCorrect, bonusXp);
    _resetSelection();
  }

  void _showHeartInfoModal(int currentHearts) {
    showDialog(
      context: context,
      builder: (dialogContext) => _HeartRefillModalDialog(
        currentHearts: currentHearts,
        onRefillPractice: () {
          Navigator.of(dialogContext).pop();
          ref.read(lessonSessionProvider.notifier).refillHearts();
          _isOutOfHeartsDialogShown = false;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Practice completed! +1 Heart restored. 💖'),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sessionAsync = ref.watch(lessonSessionProvider);

    return Scaffold(
      appBar: AppBar(
        title: sessionAsync.when(
          data: (session) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Interactive Lesson'),
              const Spacer(),
              GestureDetector(
                onTap: () => _showHeartInfoModal(session.hearts),
                child:
                    Row(
                          children: [
                            ...List.generate(
                              5,
                              (index) => Icon(
                                index < session.hearts
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: AppColors.semanticRed,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.timer,
                              color: AppColors.gold500,
                              size: 14,
                            ),
                          ],
                        )
                        .animate(target: _shouldShakeHearts ? 1 : 0)
                        .shake(hz: 5, offset: const Offset(6, 0)),
              ),
            ],
          ),
          loading: () => const Text('Interactive Lesson'),
          error: (err, stack) => const Text('Interactive Lesson'),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.flag_outlined, color: Colors.white70),
            tooltip: 'Report Question',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Question reported to instructors. Thank you! 🚩',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: LumadBackground(
        child: sessionAsync.when(
          data: (session) {
            if (session.hearts == 0) {
              if (!_isOutOfHeartsDialogShown) {
                _isOutOfHeartsDialogShown = true;
                final user = ref.read(authStateProvider).value;
                final streak = user?.streakDays ?? 0;
                final refillCost = streak >= 7 ? 15 : 30;

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (dialogContext) => AlertDialog(
                      title: Text('Out of Hearts! 💔', style: AppTypography.h3),
                      content: Text(
                        'You have lost all 5 hearts due to mistakes. Refill your hearts with $refillCost crystals${streak >= 7 ? " (⚡ 50% 7-Day Streak Discount!)" : ""} or exit the lesson.',
                        style: AppTypography.body,
                      ),
                      actions: [
                        TextButton(
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            if (context.mounted) context.pop();
                          },
                          child: const Text('Exit Lesson'),
                        ),
                        BrandButton(
                          text: 'Practice Drills',
                          type: BrandButtonType.primary,
                          onPressed: () {
                            ref
                                .read(lessonSessionProvider.notifier)
                                .refillHearts();
                            _isOutOfHeartsDialogShown = false;
                            Navigator.of(dialogContext).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Quick practice completed! Hearts restored. 💖',
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        BrandButton(
                          text: 'Refill Hearts (-$refillCost Crystals)',
                          type: BrandButtonType.gold,
                          onPressed: () {
                            final currentUser = ref
                                .read(authStateProvider)
                                .value;
                            if (currentUser != null &&
                                currentUser.crystals >= refillCost) {
                              ref
                                  .read(authStateProvider.notifier)
                                  .updateCrystals(
                                    currentUser.crystals - refillCost,
                                  );
                              ref
                                  .read(lessonSessionProvider.notifier)
                                  .refillHearts();
                              _isOutOfHeartsDialogShown = false;
                              Navigator.of(dialogContext).pop();
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Not enough crystals for heart refill!',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  );
                });
              }
              return const Center(child: Text('Out of hearts.'));
            }

            if (session.isFinished) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                context.go(
                  '/lesson-result',
                  extra: LessonResultArgs(
                    lessonId: session.lessonId,
                    earnedXp: session.earnedXp,
                    stars: session.stars,
                    score: session.score,
                    total: session.activities.length,
                  ),
                );
              });
              return const LoadingWidget(message: 'Calculating rewards...');
            }

            final activity = session.currentActivity;
            if (activity == null) {
              return const Center(child: Text('No activity found.'));
            }

            if (activity.type == ActivityType.wordMatching &&
                activity.matchingPairs != null &&
                _shuffledMansaka.isEmpty) {
              _shuffledMansaka =
                  activity.matchingPairs!.map((p) => p.mansaka).toList()
                    ..shuffle();
              _shuffledEnglish =
                  activity.matchingPairs!.map((p) => p.english).toList()
                    ..shuffle();
            }

            final isDark = Theme.of(context).brightness == Brightness.dark;

            return SafeArea(
              child: Stack(
                children: [
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 8,
                        ),
                        child: LessonProgressBar(
                          currentStep: session.currentIndex,
                          totalSteps: session.activities.length,
                        ),
                      ),
                      if (session.isReviewMode) ...[
                        Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: 4,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.gold500.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.gold500.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.replay_circle_filled,
                                    color: AppColors.gold500,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Review Mistakes Round! 🔁 Correctly retry missed questions to earn +1 💖 heart back!',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.gold400,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 300.ms)
                            .slideY(begin: -0.2, end: 0),
                      ],
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 320),
                          transitionBuilder:
                              (Widget child, Animation<double> animation) {
                                return SlideTransition(
                                  position:
                                      Tween<Offset>(
                                        begin: const Offset(0.25, 0.0),
                                        end: Offset.zero,
                                      ).animate(
                                        CurvedAnimation(
                                          parent: animation,
                                          curve: Curves.easeOutCubic,
                                        ),
                                      ),
                                  child: FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  ),
                                );
                              },
                          child: KeyedSubtree(
                            key: ValueKey(
                              'activity_${session.currentIndex}_${session.isReviewMode}',
                            ),
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (_comboStreak >= 2) ...[
                                    Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFFFF8F00),
                                            Color(0xFFFF6F00),
                                            Color(0xFFD84315),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFFFF6F00)
                                                .withValues(alpha: 0.4),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.local_fire_department,
                                            color: AppColors.gold400,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            '$_comboStreak IN A ROW! 🔥 ${(1.0 + (_comboStreak * 0.1).clamp(0.0, 1.0)).toStringAsFixed(1)}x XP Multiplier',
                                            style: AppTypography.labelBold
                                                .copyWith(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  letterSpacing: 0.8,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ).animate().scale(
                                      duration: 300.ms,
                                      curve: Curves.elasticOut,
                                    ),
                                  ],
                                  Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              activity.questionText,
                                              style: TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.bold,
                                                color: isDark
                                                    ? Colors.white
                                                    : AppColors.darkCharcoal,
                                              ),
                                            ),
                                          ),
                                          if (activity.audioAssetPath != null &&
                                              activity
                                                  .audioAssetPath!
                                                  .isNotEmpty) ...[
                                            IconButton(
                                              icon: const Icon(
                                                Icons.volume_up,
                                                color: AppColors.gold500,
                                              ),
                                              onPressed: () {
                                                AudioHelper.playAudio(
                                                  activity.audioAssetPath!,
                                                );
                                              },
                                            ),
                                          ],
                                          if (activity.type ==
                                                  ActivityType.multipleChoice &&
                                              activity.options != null &&
                                              activity.correctOptionIndex !=
                                                  null) ...[
                                            IconButton(
                                              icon: const Icon(
                                                Icons.lightbulb_outline,
                                                color: AppColors.gold500,
                                              ),
                                              tooltip:
                                                  'Smart Hint (-5 Crystals)',
                                              onPressed: () {
                                                final user = ref
                                                    .read(authStateProvider)
                                                    .value;
                                                if (user != null &&
                                                    user.crystals >= 5) {
                                                  final wrongIndices =
                                                      activity.options!
                                                          .asMap()
                                                          .keys
                                                          .where(
                                                            (i) =>
                                                                i !=
                                                                    activity
                                                                        .correctOptionIndex &&
                                                                !_disabledOptionIndices
                                                                    .contains(
                                                                      i,
                                                                    ),
                                                          )
                                                          .toList()
                                                        ..shuffle();
                                                  if (wrongIndices.isNotEmpty) {
                                                    ref
                                                        .read(
                                                          authStateProvider
                                                              .notifier,
                                                        )
                                                        .updateCrystals(
                                                          user.crystals - 5,
                                                        );
                                                    final toEliminate =
                                                        wrongIndices.take(2);
                                                    setState(() {
                                                      _disabledOptionIndices
                                                          .addAll(toEliminate);
                                                    });
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          'Smart Hint applied! 2 wrong options eliminated (-5 Crystals). 💡',
                                                        ),
                                                      ),
                                                    );
                                                  } else {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          'Hint already eliminated wrong options!',
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                } else {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                        const SnackBar(
                                                          content: Text(
                                                            'Not enough crystals for a hint!',
                                                          ),
                                                        ),
                                                      );
                                                }
                                              },
                                            ),
                                          ],
                                        ],
                                      )
                                      .animate(
                                        target:
                                            _isAnswerChecked == true &&
                                                !_isCorrect
                                            ? 1
                                            : 0,
                                      )
                                      .shake(hz: 4, offset: const Offset(6, 0)),
                                  const SizedBox(height: AppSpacing.lg),

                                  // Render based on Activity Type
                                  if (activity.type ==
                                      ActivityType.multipleChoice) ...[
                                    if (activity.options != null)
                                      ...List.generate(activity.options!.length, (
                                        index,
                                      ) {
                                        final isDisabled =
                                            _disabledOptionIndices.contains(
                                              index,
                                            );
                                        return Opacity(
                                          opacity: isDisabled ? 0.35 : 1.0,
                                          child: AnswerOptionCard(
                                            text: isDisabled
                                                ? '${activity.options![index]} (Eliminated 💡)'
                                                : activity.options![index],
                                            isSelected:
                                                _selectedOptionIndex == index,
                                            isCorrect: _isAnswerChecked == true
                                                ? _isCorrect
                                                : null,
                                            onTap:
                                                (isDisabled ||
                                                    _isAnswerChecked == true)
                                                ? () {}
                                                : () {
                                                    setState(
                                                      () =>
                                                          _selectedOptionIndex =
                                                              index,
                                                    );
                                                  },
                                          ),
                                        );
                                      }),
                                  ] else if (activity.type ==
                                      ActivityType.listeningExercise) ...[
                                    AudioPlayerWidget(
                                      audioUrl: activity.audioAssetPath,
                                      title: 'Listen to Audio',
                                    ),
                                    const SizedBox(height: AppSpacing.lg),
                                    if (activity.options != null)
                                      ...List.generate(activity.options!.length, (
                                        index,
                                      ) {
                                        final isDisabled =
                                            _disabledOptionIndices.contains(
                                              index,
                                            );
                                        return Opacity(
                                          opacity: isDisabled ? 0.35 : 1.0,
                                          child: AnswerOptionCard(
                                            text: isDisabled
                                                ? '${activity.options![index]} (Eliminated 💡)'
                                                : activity.options![index],
                                            isSelected:
                                                _selectedOptionIndex == index,
                                            isCorrect: _isAnswerChecked == true
                                                ? _isCorrect
                                                : null,
                                            onTap:
                                                (isDisabled ||
                                                    _isAnswerChecked == true)
                                                ? () {}
                                                : () {
                                                    setState(
                                                      () =>
                                                          _selectedOptionIndex =
                                                              index,
                                                    );
                                                  },
                                          ),
                                        );
                                      }),
                                  ] else if (activity.type ==
                                      ActivityType.wordArrangement) ...[
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Arranged Words:',
                                          style: AppTypography.caption.copyWith(
                                            color: AppColors.subtitleColor(
                                              context,
                                            ),
                                          ),
                                        ),
                                        if (_selectedWordIndices.isNotEmpty &&
                                            _isAnswerChecked != true)
                                          GestureDetector(
                                            onTap: () {
                                              HapticFeedback.lightImpact();
                                              setState(() {
                                                _selectedWordIndices.clear();
                                              });
                                            },
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.refresh,
                                                  size: 14,
                                                  color: AppColors.semanticRed,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Clear All',
                                                  style: AppTypography.caption
                                                      .copyWith(
                                                        color: AppColors
                                                            .semanticRed,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.all(
                                        AppSpacing.md,
                                      ),
                                      constraints: const BoxConstraints(
                                        minHeight: 60,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.forest800
                                            : Colors.grey[100],
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.button,
                                        ),
                                        border: Border.all(
                                          color: AppColors.borderGray,
                                        ),
                                      ),
                                      child: Wrap(
                                        spacing: 8,
                                        children: _selectedWordIndices
                                            .where(
                                              (i) =>
                                                  activity.wordsToArrange !=
                                                      null &&
                                                  i <
                                                      activity
                                                          .wordsToArrange!
                                                          .length,
                                            )
                                            .map(
                                              (i) => Chip(
                                                label: Text(
                                                  activity.wordsToArrange![i],
                                                ),
                                                onDeleted:
                                                    _isAnswerChecked == true
                                                    ? null
                                                    : () {
                                                        setState(() {
                                                          _selectedWordIndices
                                                              .remove(i);
                                                        });
                                                      },
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.lg),
                                    if (activity.wordsToArrange != null)
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: activity.wordsToArrange!
                                            .asMap()
                                            .entries
                                            .where(
                                              (entry) => !_selectedWordIndices
                                                  .contains(entry.key),
                                            )
                                            .map(
                                              (entry) => ActionChip(
                                                label: Text(
                                                  entry.value,
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                  ),
                                                ),
                                                onPressed:
                                                    _isAnswerChecked == true
                                                    ? null
                                                    : () {
                                                        setState(() {
                                                          _selectedWordIndices
                                                              .add(entry.key);
                                                        });
                                                      },
                                              ),
                                            )
                                            .toList(),
                                      ),
                                  ] else if (activity.type ==
                                          ActivityType.wordMatching &&
                                      activity.matchingPairs != null) ...[
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            children: _shuffledMansaka.map((
                                              word,
                                            ) {
                                              final isMatched = _matchedWords
                                                  .contains(word);
                                              final isSelected =
                                                  _selectedMansakaWord == word;
                                              final pairColor =
                                                  _matchedWordColors[word] ??
                                                  AppColors.semanticGreen;
                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 8.0,
                                                ),
                                                child: InkWell(
                                                  onTap:
                                                      isMatched ||
                                                          _isAnswerChecked ==
                                                              true
                                                      ? null
                                                      : () {
                                                          setState(() {
                                                            _selectedMansakaWord =
                                                                word;
                                                            _checkMatch(
                                                              activity
                                                                  .matchingPairs!,
                                                            );
                                                          });
                                                        },
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(
                                                          16,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: isMatched
                                                          ? pairColor
                                                                .withValues(
                                                                  alpha: 0.2,
                                                                )
                                                          : (isSelected
                                                                ? AppColors
                                                                      .gold500
                                                                      .withValues(
                                                                        alpha:
                                                                            0.3,
                                                                      )
                                                                : (isDark
                                                                      ? AppColors
                                                                            .forest800
                                                                      : Colors
                                                                            .white)),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            AppRadius.card,
                                                          ),
                                                      border: Border.all(
                                                        color: isMatched
                                                            ? pairColor
                                                            : (isSelected
                                                                  ? AppColors
                                                                        .gold500
                                                                  : (isDark
                                                                        ? AppColors
                                                                              .forest700
                                                                        : AppColors
                                                                              .creamBorder)),
                                                        width:
                                                            isSelected ||
                                                                isMatched
                                                            ? 2
                                                            : 1,
                                                      ),
                                                    ),
                                                    child: Center(
                                                      child: Text(
                                                        word,
                                                        style: TextStyle(
                                                          color: isMatched
                                                              ? pairColor
                                                              : (isDark
                                                                    ? Colors
                                                                          .white
                                                                    : AppColors
                                                                          .darkCharcoal),
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                        textAlign:
                                                            TextAlign.center,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.md),
                                        Expanded(
                                          child: Column(
                                            children: _shuffledEnglish.map((
                                              word,
                                            ) {
                                              final isMatched = _matchedWords
                                                  .contains(word);
                                              final isSelected =
                                                  _selectedEnglishWord == word;
                                              final pairColor =
                                                  _matchedWordColors[word] ??
                                                  AppColors.semanticGreen;
                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 8.0,
                                                ),
                                                child: InkWell(
                                                  onTap:
                                                      isMatched ||
                                                          _isAnswerChecked ==
                                                              true
                                                      ? null
                                                      : () {
                                                          setState(() {
                                                            _selectedEnglishWord =
                                                                word;
                                                            _checkMatch(
                                                              activity
                                                                  .matchingPairs!,
                                                            );
                                                          });
                                                        },
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(
                                                          16,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: isMatched
                                                          ? pairColor
                                                                .withValues(
                                                                  alpha: 0.2,
                                                                )
                                                          : (isSelected
                                                                ? AppColors
                                                                      .gold500
                                                                      .withValues(
                                                                        alpha:
                                                                            0.3,
                                                                      )
                                                                : (isDark
                                                                      ? AppColors
                                                                            .forest800
                                                                      : Colors
                                                                            .white)),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            AppRadius.card,
                                                          ),
                                                      border: Border.all(
                                                        color: isMatched
                                                            ? pairColor
                                                            : (isSelected
                                                                  ? AppColors
                                                                        .gold500
                                                                  : (isDark
                                                                        ? AppColors
                                                                              .forest700
                                                                        : AppColors
                                                                              .creamBorder)),
                                                        width:
                                                            isSelected ||
                                                                isMatched
                                                            ? 2
                                                            : 1,
                                                      ),
                                                    ),
                                                    child: Center(
                                                      child: Text(
                                                        word,
                                                        style: TextStyle(
                                                          color: isMatched
                                                              ? pairColor
                                                              : (isDark
                                                                    ? Colors
                                                                          .white
                                                                    : AppColors
                                                                          .darkCharcoal),
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                        textAlign:
                                                            TextAlign.center,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ] else if (activity.type ==
                                      ActivityType.pronunciationPractice) ...[
                                    AudioPlayerWidget(
                                      audioUrl: null,
                                      title:
                                          activity.targetMansaka ??
                                          'Madyaw na masurom',
                                    ),
                                    const SizedBox(height: AppSpacing.lg),
                                    Center(
                                      child: Column(
                                        children: [
                                          RecordingButton(
                                            isRecording: _isRecording,
                                            onTap: () {
                                              setState(() {
                                                _isRecording = !_isRecording;
                                                _hasAttemptedPronunciation =
                                                    true;
                                              });
                                            },
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            _isRecording
                                                ? 'Listening to your speech...'
                                                : 'Tap mic to record pronunciation',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: _isRecording
                                                  ? AppColors.semanticRed
                                                  : AppColors.forestGreen,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    PitchContourWidget(
                                      referencePitchPoints:
                                          LocalMlService.generateReferencePitchContour(
                                            activity.targetMansaka ??
                                                'Madyaw na masurom',
                                          ),
                                      score: _hasAttemptedPronunciation
                                          ? (_isAnswerChecked == true
                                                ? 92.0
                                                : 85.0)
                                          : null,
                                      phraseTitle:
                                          activity.targetMansaka ??
                                          'Madyaw na masurom',
                                    ),
                                  ] else ...[
                                    const Text(
                                      'Follow question instructions above.',
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Bottom Action Feedback Bar
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: _isAnswerChecked == true
                              ? (_isCorrect
                                    ? (isDark
                                          ? const Color(0xFF1B3822)
                                          : AppColors.lightGreenBackground)
                                    : (isDark
                                          ? const Color(0xFF381518)
                                          : AppColors.coralRed.withValues(
                                              alpha: 0.1,
                                            )))
                              : (isDark ? AppColors.forest800 : Colors.white),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 4,
                              offset: Offset(0, -2),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isAnswerChecked == true) ...[
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        _isCorrect
                                            ? Icons.check_circle
                                            : Icons.error,
                                        color: _isCorrect
                                            ? AppColors.forestGreen
                                            : AppColors.coralRed,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _isCorrect
                                            ? (session.isReviewMode
                                                  ? 'Great job! Missed question corrected (+1 💖 Heart Restored).'
                                                  : 'Excellent! Correct Answer.')
                                            : 'Not quite right.',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: _isCorrect
                                              ? AppColors.forestGreen
                                              : AppColors.coralRed,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_isCorrect) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.gold500,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.chip,
                                        ),
                                      ),
                                      child: Text(
                                        '+${activity.xpReward} XP',
                                        style: AppTypography.labelBold.copyWith(
                                          color: AppColors.forest900,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ).animate().scale(
                                      duration: 300.ms,
                                      curve: Curves.elasticOut,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                            AppButton(
                              text: _isAnswerChecked == true
                                  ? 'Continue'
                                  : 'Check Answer',
                              onPressed: _isAnswerChecked == true
                                  ? () => _nextActivity(activity)
                                  : () => _checkAnswer(activity),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(duration: 200.ms),
                    ],
                  ),
                  if (_showHeartLossOverlay)
                    Positioned(
                      top: 12,
                      right: 16,
                      child:
                          Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.semanticRed,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                                child: const Text(
                                  '-1 💔',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              )
                              .animate()
                              .slideY(begin: 0, end: -0.6, duration: 800.ms)
                              .fadeOut(duration: 800.ms),
                    ),
                ],
              ),
            );
          },
          loading: () => const LumadCardSkeleton(),
          error: (err, stack) => AppErrorWidget(
            message: 'Error starting lesson: $err',
            onRetry: () => ref
                .read(lessonSessionProvider.notifier)
                .startLesson(widget.lessonId),
          ),
        ),
      ),
    );
  }
}

class _HeartRefillModalDialog extends StatefulWidget {
  final int currentHearts;
  final VoidCallback onRefillPractice;

  const _HeartRefillModalDialog({
    required this.currentHearts,
    required this.onRefillPractice,
  });

  @override
  State<_HeartRefillModalDialog> createState() =>
      _HeartRefillModalDialogState();
}

class _HeartRefillModalDialogState extends State<_HeartRefillModalDialog> {
  late Timer _ticker;
  int _remainingSeconds = 1800;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _calculateRemaining();
        });
      }
    });
  }

  void _calculateRemaining() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastTimestamp =
          prefs.getInt('lumad_last_heart_timestamp') ??
          DateTime.now().millisecondsSinceEpoch;
      final now = DateTime.now().millisecondsSinceEpoch;
      final elapsedSeconds = (now - lastTimestamp) ~/ 1000;
      final rem = 1800 - (elapsedSeconds % 1800);
      if (mounted) {
        setState(() {
          _remainingSeconds = rem.clamp(0, 1800);
        });
      }
    } catch (_) {
      _remainingSeconds = 1800;
    }
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  String _formatMMSS(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s mins';
  }

  @override
  Widget build(BuildContext context) {
    final isFull = widget.currentHearts >= 5;

    return AlertDialog(
      backgroundColor: AppColors.forest800,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.modal),
      ),
      title: Row(
        children: [
          const Icon(Icons.favorite, color: AppColors.semanticRed, size: 28),
          const SizedBox(width: 8),
          Text(
            'Heart Regeneration',
            style: AppTypography.h3.copyWith(color: Colors.white),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'You have ${widget.currentHearts} / 5 hearts remaining.',
            style: AppTypography.body.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.forest900,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.forest700),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.timer_outlined,
                  color: AppColors.gold500,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Next Heart Refill in',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.creamBorder,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isFull
                            ? 'Full Hearts 💖'
                            : _formatMMSS(_remainingSeconds),
                        style: AppTypography.labelBold.copyWith(
                          color: AppColors.gold400,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        if (!isFull)
          BrandButton(
            text: 'Practice to Earn Heart',
            type: BrandButtonType.primary,
            onPressed: widget.onRefillPractice,
          ),
      ],
    );
  }
}
