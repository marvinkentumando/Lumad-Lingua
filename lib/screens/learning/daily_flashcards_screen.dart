import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:confetti/confetti.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/app_config.dart';
import '../../utils/constants.dart';
import '../../models/vocabulary_model.dart';
import '../../data/mock_vocabulary.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dictionary_provider.dart';
import '../../providers/daily_quests_provider.dart';
import '../../providers/theme_provider.dart';
import '../../models/daily_quest_model.dart';
import '../../utils/audio_helper.dart';
import '../../services/background_music_service.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/lumad_detail_navbar.dart';

class DailyFlashcardsScreen extends ConsumerStatefulWidget {
  const DailyFlashcardsScreen({super.key});

  @override
  ConsumerState<DailyFlashcardsScreen> createState() =>
      _DailyFlashcardsScreenState();
}

class _DailyFlashcardsScreenState extends ConsumerState<DailyFlashcardsScreen>
    with SingleTickerProviderStateMixin {
  late List<VocabularyModel> _dailyWords;
  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _isCompleted = false;
  bool _isThrowing = false;
  bool _rewardGrantedThisSession = false;
  late ConfettiController _confettiController;
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  @override
  void initState() {
    super.initState();
    BackgroundMusicService.instance.pauseForScreen();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _flipAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );
    _loadDailyWords();
  }

  Future<void> _loadDailyWords() async {
    try {
      final repo = ref.read(dictionaryRepositoryProvider);
      final words = await repo.getVocabulary();
      final now = DateTime.now();
      final dateSeed = now.year * 10000 + now.month * 100 + now.day;
      final random = Random(dateSeed);
      final listToShuffle = words.isNotEmpty
          ? words
          : (AppConfig.isMockBackend
                ? mockVocabularyList
                : <VocabularyModel>[]);
      if (listToShuffle.isNotEmpty && mounted) {
        final shuffled = List<VocabularyModel>.from(listToShuffle)
          ..shuffle(random);
        setState(() {
          _dailyWords = shuffled.take(10).toList();
        });
      }
    } catch (_) {
      if (AppConfig.isMockBackend && mounted) {
        final now = DateTime.now();
        final dateSeed = now.year * 10000 + now.month * 100 + now.day;
        final random = Random(dateSeed);
        final shuffled = List<VocabularyModel>.from(mockVocabularyList)
          ..shuffle(random);
        setState(() {
          _dailyWords = shuffled.take(10).toList();
        });
      }
    }
  }

  @override
  void dispose() {
    BackgroundMusicService.instance.resumeForScreen();
    _confettiController.dispose();
    _flipController.dispose();
    super.dispose();
  }

  void _flipCard() {
    HapticFeedback.lightImpact();
    if (_flipController.isAnimating) return;
    AudioHelper.playSfx(
      AudioHelper.sfxClick,
      enabled: ref.read(soundEffectsProvider),
    );
    if (_isFlipped) {
      _flipController.reverse().then((_) {
        if (mounted) setState(() => _isFlipped = false);
      });
    } else {
      _flipController.forward().then((_) {
        if (mounted) {
          setState(() => _isFlipped = true);
          final currentWord = _dailyWords[_currentIndex];
          final audioUrl = currentWord.audioUrl;
          if (audioUrl != null && audioUrl.isNotEmpty) {
            AudioHelper.playAudio(audioUrl);
          }
        }
      });
    }
  }

  void _nextCard() async {
    if (_isThrowing) return;
    if (_currentIndex < _dailyWords.length - 1) {
      HapticFeedback.mediumImpact();
      AudioHelper.playSfx(
        AudioHelper.sfxCorrect,
        enabled: ref.read(soundEffectsProvider),
      );
      setState(() {
        _isThrowing = true;
      });
      await Future.delayed(const Duration(milliseconds: 250));
      if (mounted) {
        _flipController.value = 0.0;
        setState(() {
          _currentIndex++;
          _isFlipped = false;
          _isThrowing = false;
        });
      }
    } else {
      setState(() {
        _isCompleted = true;
      });
      _confettiController.play();
      AudioHelper.playSfx(
        AudioHelper.sfxSuccess,
        enabled: ref.read(soundEffectsProvider),
      );

      // Increment daily quest progress for flashcards
      ref
          .read(dailyQuestsProvider.notifier)
          .incrementProgress(QuestType.flashcards);

      // Check if already completed today to prevent XP / crystal farming
      try {
        final user = ref.read(authStateProvider).value;
        final userId = user?.id ?? 'guest';
        final now = DateTime.now();
        final key =
            'lumad_daily_flashcards_${userId}_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
        final prefs = await SharedPreferences.getInstance();
        final alreadyCompleted = prefs.getBool(key) ?? false;

        if (!alreadyCompleted) {
          await prefs.setBool(key, true);
          if (mounted) {
            setState(() {
              _rewardGrantedThisSession = true;
            });
          }
          // Reward user with +50 XP and +10 Crystals once per day
          final authNotifier = ref.read(authStateProvider.notifier);
          if (user != null) {
            authNotifier.addXp(50);
            authNotifier.updateCrystals(user.crystals + 10);
          }
        }
      } catch (_) {}
    }
  }

  Widget _buildCardContent(VocabularyModel word, {required bool isBack}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isBack
              ? [AppColors.forest700, AppColors.forest800, AppColors.forest900]
              : [
                  const Color(0xFFFFD54F),
                  AppColors.gold500,
                  const Color(0xFFFFA000),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.modal),
        border: Border.all(
          color: isBack ? AppColors.gold500 : AppColors.gold700,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: isBack ? Colors.black45 : const Color(0xFFC78C00),
            offset: const Offset(0, 4),
            blurRadius: isBack ? 8 : 0,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isBack
                  ? AppColors.gold500.withValues(alpha: 0.2)
                  : AppColors.forest900.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isBack ? 'ENGLISH DEFINITION' : 'MANSAKA HEADWORD',
              style: AppTypography.labelBold.copyWith(
                color: isBack ? AppColors.gold400 : AppColors.forest900,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            isBack ? word.translation : word.headword,
            style: AppTypography.h1ExtraBold.copyWith(
              color: isBack ? Colors.white : AppColors.forest900,
              fontSize: isBack ? 26 : 36,
            ),
            textAlign: TextAlign.center,
          ),
          if (!isBack && word.partOfSpeech.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              '(${word.partOfSpeech})',
              style: AppTypography.body.copyWith(color: AppColors.forest900),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.touch_app,
                color: isBack ? AppColors.gold400 : AppColors.forest900,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                'Tap anywhere to flip card',
                style: AppTypography.caption.copyWith(
                  color: isBack ? AppColors.gold400 : AppColors.forest900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_dailyWords.isEmpty) {
      return Scaffold(
        appBar: const LumadDetailNavbar(
          title: 'Daily Flashcards',
        ),
        body: LumadBackground(
          child: Center(
            child: Text(
              'No vocabulary available.',
              style: AppTypography.h3.copyWith(color: Colors.white),
            ),
          ),
        ),
      );
    }

    if (_isCompleted) {
      return Scaffold(
        appBar: const LumadDetailNavbar(
          title: 'Daily Flashcards',
        ),
        body: LumadBackground(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: BrandCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.celebration,
                          size: 64,
                          color: AppColors.gold500,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Daily Flashcards Complete!',
                          style: AppTypography.h2.copyWith(color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'You reviewed all 10 daily Mansaka vocabulary words.',
                          style: AppTypography.body.copyWith(
                            color: AppColors.creamBorder,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _rewardGrantedThisSession
                                ? AppColors.gold500.withValues(alpha: 0.2)
                                : Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(AppRadius.card),
                            border: Border.all(
                              color: _rewardGrantedThisSession
                                  ? AppColors.gold500
                                  : AppColors.creamBorder,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _rewardGrantedThisSession
                                    ? Icons.flash_on
                                    : Icons.repeat,
                                color: _rewardGrantedThisSession
                                    ? AppColors.gold400
                                    : Colors.white70,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _rewardGrantedThisSession
                                    ? '+50 XP • +10 Crystals Earned! 💎'
                                    : 'Practice Complete (Daily Reward Already Claimed)',
                                style: AppTypography.labelBold.copyWith(
                                  color: _rewardGrantedThisSession
                                      ? AppColors.gold400
                                      : Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        BrandButton(
                          text: 'Back to Home',
                          type: BrandButtonType.gold,
                          onPressed: () => context.go('/home'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              ConfettiWidget(
                confettiController: _confettiController,
                blastDirectionality: BlastDirectionality.explosive,
                shouldLoop: false,
                colors: const [
                  AppColors.gold500,
                  AppColors.forestGreen,
                  Colors.amber,
                ],
              ),
            ],
          ),
        ),
      );
    }

    final word = _dailyWords[_currentIndex];

    return Scaffold(
      appBar: const LumadDetailNavbar(
        title: 'Daily Flashcards',
      ),
      body: LumadBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.gold500.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.gold500.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    'Card ${_currentIndex + 1} of ${_dailyWords.length}',
                    style: AppTypography.labelBold.copyWith(
                      color: AppColors.gold400,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Flashcard Flip View with Stacked Feel & 3D Flip Animation
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Background stacked card showing the next card with subtle 3D scale and vertical offset
                      if (_currentIndex < _dailyWords.length - 1)
                        Positioned(
                          top: 14,
                          left: 12,
                          right: 12,
                          bottom: -14,
                          child: IgnorePointer(
                            child: Transform.scale(
                              scale: 0.94,
                              child: Opacity(
                                opacity: 0.75,
                                child: _buildCardContent(
                                  _dailyWords[_currentIndex + 1],
                                  isBack: false,
                                ),
                              ),
                            ),
                          ),
                        ),
                      // Active card with physics trajectory slide/throw and 3D flip animation
                      AnimatedSlide(
                        duration: const Duration(milliseconds: 300),
                        offset: _isThrowing
                            ? const Offset(-2.4, 0.35)
                            : Offset.zero,
                        curve: Curves.easeInBack,
                        child: AnimatedRotation(
                          duration: const Duration(milliseconds: 300),
                          turns: _isThrowing ? -0.25 : 0.0,
                          curve: Curves.easeInBack,
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 250),
                            opacity: _isThrowing ? 0.0 : 1.0,
                            child: GestureDetector(
                              onTap: _flipCard,
                              child: AnimatedBuilder(
                                animation: _flipAnimation,
                                builder: (context, child) {
                                  final angle = _flipAnimation.value * pi;
                                  final showBack = angle >= pi / 2;
                                  // Perspective matrix setting (0.0012) for realistic 3D depth tilt
                                  final transform = Matrix4.identity()
                                    ..setEntry(3, 2, 0.0012)
                                    ..rotateY(angle);

                                  return Transform(
                                    transform: transform,
                                    alignment: Alignment.center,
                                    child: showBack
                                        ? Transform(
                                            transform: Matrix4.identity()
                                              ..rotateY(pi),
                                            alignment: Alignment.center,
                                            child: _buildCardContent(
                                              word,
                                              isBack: true,
                                            ),
                                          )
                                        : _buildCardContent(
                                            word,
                                            isBack: false,
                                          ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Next Button
                BrandButton(
                  text: _currentIndex < _dailyWords.length - 1
                      ? 'Next Card'
                      : 'Complete Review',
                  type: BrandButtonType.gold,
                  onPressed: _nextCard,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
