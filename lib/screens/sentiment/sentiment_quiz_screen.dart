import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:confetti/confetti.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/daily_quests_provider.dart';
import '../../providers/theme_provider.dart';
import '../../models/daily_quest_model.dart';
import '../../utils/audio_helper.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/celebratory_confetti_widget.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/lumad_detail_navbar.dart';

enum SentimentTone { positive, neutral, negative }

enum QuizDifficulty { all, easy, medium, hard }

class SentimentQuizItem {
  final String mansakaText;
  final String englishTranslation;
  final SentimentTone tone;
  final String explanation;
  final QuizDifficulty difficulty;

  const SentimentQuizItem({
    required this.mansakaText,
    required this.englishTranslation,
    required this.tone,
    required this.explanation,
    this.difficulty = QuizDifficulty.easy,
  });
}

class SentimentQuizScreen extends ConsumerStatefulWidget {
  const SentimentQuizScreen({super.key});

  @override
  ConsumerState<SentimentQuizScreen> createState() =>
      _SentimentQuizScreenState();
}

class _SentimentQuizScreenState extends ConsumerState<SentimentQuizScreen> {
  late List<SentimentQuizItem> _quizItems;
  final List<SentimentQuizItem> _incorrectQuestions = [];
  int _currentIndex = 0;
  int _score = 0;
  SentimentTone? _selectedTone;
  bool _hasAnswered = false;
  bool _isCompleted = false;
  bool _rewardGrantedThisSession = false;
  bool _showReviewDetails = false;
  QuizDifficulty _selectedDifficulty = QuizDifficulty.all;
  late ConfettiController _confettiController;

  static const List<SentimentQuizItem> _allQuestions = [
    // --- EASY LEVEL (Clear Emotional Keywords) ---
    SentimentQuizItem(
      mansakaText: 'Madyaw na masurom sang tanan sakop sang banwa!',
      englishTranslation: 'Good morning to everyone in the community!',
      tone: SentimentTone.positive,
      explanation:
          '"Madyaw" means good/blessed and conveys warm community goodwill.',
      difficulty: QuizDifficulty.easy,
    ),
    SentimentQuizItem(
      mansakaText: 'Malipayon ako nga nakita ko kamo kuman na adlaw.',
      englishTranslation: 'I am joyful that I met you all today.',
      tone: SentimentTone.positive,
      explanation:
          '"Malipayon" expresses joy and happiness upon meeting others.',
      difficulty: QuizDifficulty.easy,
    ),
    SentimentQuizItem(
      mansakaText: 'Kagawad sang kalipay ang aton pag-ambahanay.',
      englishTranslation: 'Our togetherness brings joy to the tribe.',
      tone: SentimentTone.positive,
      explanation: '"Kalipay" directly signifies happiness and fellowship.',
      difficulty: QuizDifficulty.easy,
    ),
    SentimentQuizItem(
      mansakaText: 'Hain ang dalan padulong sa sentro sang banwa?',
      englishTranslation: 'Where is the road heading towards the town center?',
      tone: SentimentTone.neutral,
      explanation:
          'Asking for directions is a factual, objective question without emotional polarity.',
      difficulty: QuizDifficulty.easy,
    ),
    SentimentQuizItem(
      mansakaText: 'Aadi yang kanmo mga isu sang balay.',
      englishTranslation: 'Your children are here at home.',
      tone: SentimentTone.neutral,
      explanation: 'A simple factual statement stating current location.',
      difficulty: QuizDifficulty.easy,
    ),
    SentimentQuizItem(
      mansakaText: 'Masakit ang ako ulo kag tiyan kuman.',
      englishTranslation: 'My head and stomach hurt right now.',
      tone: SentimentTone.negative,
      explanation: '"Masakit" indicates physical pain and discomfort.',
      difficulty: QuizDifficulty.easy,
    ),
    SentimentQuizItem(
      mansakaText: 'Subo kaayo tungod sa pagkawala sang aton pananum.',
      englishTranslation: 'Very sad because of the loss of our crops.',
      tone: SentimentTone.negative,
      explanation: '"Subo" means sadness and grief over lost harvest.',
      difficulty: QuizDifficulty.easy,
    ),
    SentimentQuizItem(
      mansakaText: 'À! Dili ako mapanaw sang marawi.',
      englishTranslation: 'No! I will not go far away.',
      tone: SentimentTone.negative,
      explanation:
          '"À!" is an exclamation of distress or negative refusal.',
      difficulty: QuizDifficulty.easy,
    ),

    // --- MEDIUM LEVEL (Contextual & Expressive) ---
    SentimentQuizItem(
      mansakaText: 'Mabudlay ang pagtuon apang madalag-on kita.',
      englishTranslation: 'Learning is difficult, but we will succeed.',
      tone: SentimentTone.positive,
      explanation:
          'While acknowledging difficulty, "madalag-on" expresses uplifting victory & hope.',
      difficulty: QuizDifficulty.medium,
    ),
    SentimentQuizItem(
      mansakaText: 'Matiwasay kag madyaw ang panginabuhi sang mga Lumad.',
      englishTranslation: 'Peaceful and good is the way of life of the Lumad.',
      tone: SentimentTone.positive,
      explanation: '"Matiwasay" means peaceful and serene, conveying harmony.',
      difficulty: QuizDifficulty.medium,
    ),
    SentimentQuizItem(
      mansakaText: 'Nagapasalamat kita sang bugay sang kabukiran.',
      englishTranslation: 'We give thanks for the blessings of the mountains.',
      tone: SentimentTone.positive,
      explanation:
          '"Nagapasalamat" expresses deep spiritual gratitude for harvest.',
      difficulty: QuizDifficulty.medium,
    ),
    SentimentQuizItem(
      mansakaText: 'Nagapuy-an ang aton mga apo sang duha ka siglo.',
      englishTranslation: 'Our ancestors lived here for two centuries.',
      tone: SentimentTone.neutral,
      explanation:
          'This is a historical statement stating facts about lineage.',
      difficulty: QuizDifficulty.medium,
    ),
    SentimentQuizItem(
      mansakaText: 'Akamang ko tkaw sang manok sang pagkaon.',
      englishTranslation: 'I will get you a chicken for food.',
      tone: SentimentTone.neutral,
      explanation:
          'Informative statement offering food without emotional drama.',
      difficulty: QuizDifficulty.medium,
    ),
    SentimentQuizItem(
      mansakaText: 'Aadto kamayo si ina kagabi sang hapon.',
      englishTranslation: 'My mother was there with you yesterday afternoon.',
      tone: SentimentTone.neutral,
      explanation: 'Factual statement about family whereabouts.',
      difficulty: QuizDifficulty.medium,
    ),
    SentimentQuizItem(
      mansakaText: 'Gugma sang paglayas ang kabudlay sang bagyo.',
      englishTranslation: 'Hardship and trouble brought by the heavy storm.',
      tone: SentimentTone.negative,
      explanation: '"Kabudlay" highlights storm difficulties and adversity.',
      difficulty: QuizDifficulty.medium,
    ),
    SentimentQuizItem(
      mansakaText: 'Mabug-at ang dughan tungod sa kapildehan.',
      englishTranslation: 'The heart is heavy due to defeat.',
      tone: SentimentTone.negative,
      explanation:
          '"Mabug-at ang dughan" is an idiom describing heavy grief and loss.',
      difficulty: QuizDifficulty.medium,
    ),

    // --- HARD LEVEL (Nuanced & Idiomatic Context) ---
    SentimentQuizItem(
      mansakaText:
          'Bisan pa sangunos, ginaalapdan sang kabubut-on ang aton tribu.',
      englishTranslation:
          'Even amidst trials, goodwill protects our tribe.',
      tone: SentimentTone.positive,
      explanation:
          'Complex sentence highlighting communal strength and triumph over trial.',
      difficulty: QuizDifficulty.hard,
    ),
    SentimentQuizItem(
      mansakaText: 'Tig-alapuran sang daan na tradisyon ang aton paglaum.',
      englishTranslation:
          'Preserving ancient traditions fuels our collective hope.',
      tone: SentimentTone.positive,
      explanation:
          'Expresses cultural pride, ancestral endurance, and optimism.',
      difficulty: QuizDifficulty.hard,
    ),
    SentimentQuizItem(
      mansakaText:
          'Ang pag-urog sang banwa sang Mansaka kay nagahatag sang kasigurohan.',
      englishTranslation:
          'The unity of the Mansaka people brings security and peace.',
      tone: SentimentTone.positive,
      explanation:
          'Profound cultural statement affirming safety, unity, and harmony.',
      difficulty: QuizDifficulty.hard,
    ),
    SentimentQuizItem(
      mansakaText: 'Pangitaon ta yang mga haligi sang daan na balay sang datu.',
      englishTranslation:
          'Let us look for the pillars of the chief’s ancestral home.',
      tone: SentimentTone.neutral,
      explanation:
          'Objective archeological/historical inquiry into ancient structure.',
      difficulty: QuizDifficulty.hard,
    ),
    SentimentQuizItem(
      mansakaText: 'Subaybayan yang dagan sang tubig sang salog.',
      englishTranslation: 'Observe the natural flow of the river water.',
      tone: SentimentTone.neutral,
      explanation:
          'Objective observation of natural phenomena without sentiment bias.',
      difficulty: QuizDifficulty.hard,
    ),
    SentimentQuizItem(
      mansakaText: 'Laong mo sa aadi yang kanak sanggut apang wala man.',
      englishTranslation:
          'You said my sickle was here, yet it is nowhere to be found.',
      tone: SentimentTone.negative,
      explanation:
          'Nuanced expression of mild frustration over missing tools.',
      difficulty: QuizDifficulty.hard,
    ),
    SentimentQuizItem(
      mansakaText: 'Nahadlok ang mga isu sang madulum na kagangan.',
      englishTranslation:
          'The children were frightened by the deep dark wilderness.',
      tone: SentimentTone.negative,
      explanation:
          '"Nahadlok" conveys fear and vulnerability in the dark forest.',
      difficulty: QuizDifficulty.hard,
    ),
    SentimentQuizItem(
      mansakaText: 'Pila ka oras ang paghulat sang wala niyan nag-abot.',
      englishTranslation:
          'Hours of waiting for someone who never arrived.',
      tone: SentimentTone.negative,
      explanation:
          'Nuanced negative tone expressing disappointment and unfulfilled expectation.',
      difficulty: QuizDifficulty.hard,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
    _initQuiz();
  }

  void _initQuiz() {
    List<SentimentQuizItem> pool;
    if (_selectedDifficulty == QuizDifficulty.all) {
      pool = List<SentimentQuizItem>.from(_allQuestions);
    } else {
      pool = _allQuestions
          .where((item) => item.difficulty == _selectedDifficulty)
          .toList();
    }
    pool.shuffle();
    _quizItems = pool.take(5).toList();
    _incorrectQuestions.clear();
    _currentIndex = 0;
    _score = 0;
    _selectedTone = null;
    _hasAnswered = false;
    _isCompleted = false;
    _rewardGrantedThisSession = false;
    _showReviewDetails = false;
  }

  void _changeDifficulty(QuizDifficulty newDifficulty) {
    if (_selectedDifficulty == newDifficulty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedDifficulty = newDifficulty;
      _initQuiz();
    });
  }

  void _restartQuiz() {
    HapticFeedback.lightImpact();
    setState(() {
      _initQuiz();
    });
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  void _onOptionSelected(SentimentTone tone) {
    if (_hasAnswered) return;
    HapticFeedback.lightImpact();

    final current = _quizItems[_currentIndex];
    final isCorrect = tone == current.tone;

    setState(() {
      _selectedTone = tone;
      _hasAnswered = true;
      if (isCorrect) {
        _score++;
        AudioHelper.playSfx(
          AudioHelper.sfxCorrect,
          enabled: ref.read(soundEffectsProvider),
        );
      } else {
        _incorrectQuestions.add(current);
        AudioHelper.playSfx(
          AudioHelper.sfxError,
          enabled: ref.read(soundEffectsProvider),
        );
      }
    });
  }

  void _nextQuestion() async {
    if (_currentIndex < _quizItems.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedTone = null;
        _hasAnswered = false;
      });
    } else {
      setState(() {
        _isCompleted = true;
      });
      _confettiController.play();

      ref
          .read(dailyQuestsProvider.notifier)
          .incrementProgress(QuestType.dictionary);

      try {
        final user = ref.read(authStateProvider).value;
        final userId = user?.id ?? 'guest';
        final now = DateTime.now();
        final key =
            'lumad_sentiment_quiz_${userId}_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
        final prefs = await SharedPreferences.getInstance();
        final alreadyCompleted = prefs.getBool(key) ?? false;

        if (!alreadyCompleted) {
          await prefs.setBool(key, true);
          if (mounted) {
            setState(() {
              _rewardGrantedThisSession = true;
            });
          }
          final authNotifier = ref.read(authStateProvider.notifier);
          if (user != null) {
            authNotifier.addXp(50);
            authNotifier.updateCrystals(user.crystals + 10);
          }
        }
      } catch (_) {}
    }
  }

  Widget _buildDifficultyFilterSelector(BuildContext context) {
    return Row(
      children: [
        _buildDifficultyChip(context, QuizDifficulty.all, 'All'),
        const SizedBox(width: 6),
        _buildDifficultyChip(context, QuizDifficulty.easy, 'Easy'),
        const SizedBox(width: 6),
        _buildDifficultyChip(context, QuizDifficulty.medium, 'Medium'),
        const SizedBox(width: 6),
        _buildDifficultyChip(context, QuizDifficulty.hard, 'Hard'),
      ],
    );
  }

  Widget _buildDifficultyChip(
    BuildContext context,
    QuizDifficulty difficulty,
    String label,
  ) {
    final isSelected = _selectedDifficulty == difficulty;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: GestureDetector(
        onTap: () => _changeDifficulty(difficulty),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.gold500
                : (isDark
                    ? AppColors.forest800.withValues(alpha: 0.6)
                    : AppColors.gold500.withValues(alpha: 0.15)),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? AppColors.gold700
                  : (isDark
                      ? AppColors.forest700
                      : AppColors.gold400.withValues(alpha: 0.5)),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Text(
            label,
            style: AppTypography.caption.copyWith(
              color: isSelected
                  ? AppColors.forest900
                  : (isDark ? AppColors.creamBorder : AppColors.gold800),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              fontSize: 11,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildSegmentedProgressBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final total = _quizItems.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'QUESTION ${_currentIndex + 1} OF $total',
              style: AppTypography.labelBold.copyWith(
                color: isDark ? AppColors.gold400 : AppColors.gold800,
                fontSize: 12,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              'Score: $_score',
              style: AppTypography.labelBold.copyWith(
                color: isDark ? AppColors.gold400 : AppColors.gold800,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(total, (index) {
            final isCompletedStep =
                index < _currentIndex || (_hasAnswered && index == _currentIndex);
            final isCurrentStep = index == _currentIndex;

            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 8,
                margin: EdgeInsets.only(right: index < total - 1 ? 6 : 0),
                decoration: BoxDecoration(
                  color: isCompletedStep
                      ? AppColors.gold500
                      : (isCurrentStep
                            ? AppColors.gold500.withValues(alpha: 0.5)
                            : (isDark
                                  ? AppColors.forest800
                                  : AppColors.gold500.withValues(alpha: 0.2))),
                  borderRadius: BorderRadius.circular(4),
                  border: isCurrentStep
                      ? Border.all(color: AppColors.gold400, width: 1.2)
                      : null,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildMissedQuestionsReviewSection() {
    if (_incorrectQuestions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        const SizedBox(height: AppSpacing.md),
        InkWell(
          onTap: () {
            setState(() {
              _showReviewDetails = !_showReviewDetails;
            });
          },
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.semanticRed.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: AppColors.semanticRed.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: AppColors.semanticRed,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Review Missed Questions (${_incorrectQuestions.length})',
                      style: AppTypography.labelBold.copyWith(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                Icon(
                  _showReviewDetails
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: Colors.white70,
                ),
              ],
            ),
          ),
        ),
        if (_showReviewDetails) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.forest900.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: AppColors.creamBorder.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _incorrectQuestions.map((item) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.cancel_outlined,
                            color: AppColors.semanticRed,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '"${item.mansakaText}"',
                              style: AppTypography.labelBold.copyWith(
                                color: Colors.white,
                                fontSize: 14,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'English: "${item.englishTranslation}"',
                        style: AppTypography.body.copyWith(
                          color: AppColors.creamBorder,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Correct Tone: ${item.tone.name.toUpperCase()} — ${item.explanation}',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.gold300,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isCompleted) {
      return Scaffold(
        appBar: const LumadDetailNavbar(
          title: 'Sentiment Quiz Results',
        ),
        body: LumadBackground(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: BrandCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.emoji_emotions_outlined,
                          size: 64,
                          color: AppColors.gold500,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Quiz Completed!',
                          style: AppTypography.h2.copyWith(color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'You scored $_score of ${_quizItems.length} correct in Mansaka sentiment analysis (${_selectedDifficulty.name.toUpperCase()} level).',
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
                                    ? Icons.stars
                                    : Icons.check_circle_outline,
                                color: _rewardGrantedThisSession
                                    ? AppColors.gold400
                                    : Colors.white70,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _rewardGrantedThisSession
                                    ? '+50 XP • +10 Crystals Claimed!'
                                    : 'Quiz Completed (Daily Bonus Claimed)',
                                style: AppTypography.labelBold.copyWith(
                                  color: _rewardGrantedThisSession
                                      ? AppColors.gold400
                                      : Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _buildMissedQuestionsReviewSection(),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            Expanded(
                              child: BrandButton(
                                text: 'Play Again',
                                type: BrandButtonType.gold,
                                onPressed: _restartQuiz,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: BrandButton(
                                text: 'Back to Tools',
                                type: BrandButtonType.secondary,
                                onPressed: () => context.pop(),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              CelebratoryConfettiWidget(
                confettiController: _confettiController,
                preset: ConfettiPreset.goldAndForest,
              ),
            ],
          ),
        ),
      );
    }

    final currentItem = _quizItems[_currentIndex];

    return Scaffold(
      appBar: const LumadDetailNavbar(
        title: 'Sentiment Quiz',
      ),
      body: LumadBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Difficulty Filter Selector
                _buildDifficultyFilterSelector(context),
                const SizedBox(height: AppSpacing.md),

                // Top Segmented Progress Bar
                _buildSegmentedProgressBar(context),
                const SizedBox(height: AppSpacing.lg),

                // Question Text Card
                Expanded(
                  child: SingleChildScrollView(
                    child: BrandCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.psychology,
                            size: 40,
                            color: AppColors.gold500,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'What emotional tone does this Mansaka phrase express?',
                            style: AppTypography.body.copyWith(
                              color: AppColors.creamBorder,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.forest900.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.gold500.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  '"${currentItem.mansakaText}"',
                                  style: AppTypography.h2.copyWith(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontStyle: FontStyle.italic,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '(${currentItem.englishTranslation})',
                                  style: AppTypography.body.copyWith(
                                    color: AppColors.gold300,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),

                          // Option Buttons
                          _buildOptionButton(
                            tone: SentimentTone.positive,
                            label: '😊 Positive',
                            color: AppColors.semanticGreen,
                            currentItem: currentItem,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _buildOptionButton(
                            tone: SentimentTone.neutral,
                            label: '😐 Neutral',
                            color: AppColors.gold500,
                            currentItem: currentItem,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _buildOptionButton(
                            tone: SentimentTone.negative,
                            label: '🙁 Negative',
                            color: AppColors.semanticRed,
                            currentItem: currentItem,
                          ),

                          // Answer Feedback & Explanation Box
                          if (_hasAnswered) ...[
                            const SizedBox(height: AppSpacing.lg),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _selectedTone == currentItem.tone
                                    ? AppColors.semanticGreen.withValues(
                                        alpha: 0.2,
                                      )
                                    : AppColors.semanticRed.withValues(
                                        alpha: 0.2,
                                      ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _selectedTone == currentItem.tone
                                      ? AppColors.semanticGreen
                                      : AppColors.semanticRed,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        _selectedTone == currentItem.tone
                                            ? Icons.check_circle
                                            : Icons.cancel,
                                        color: _selectedTone == currentItem.tone
                                            ? AppColors.semanticGreen
                                            : AppColors.semanticRed,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _selectedTone == currentItem.tone
                                            ? 'Correct!'
                                            : 'Incorrect',
                                        style: AppTypography.labelBold.copyWith(
                                          color:
                                              _selectedTone == currentItem.tone
                                              ? AppColors.semanticGreen
                                              : AppColors.semanticRed,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    currentItem.explanation,
                                    style: AppTypography.body.copyWith(
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            BrandButton(
                              text: _currentIndex < _quizItems.length - 1
                                  ? 'Next Question →'
                                  : 'See Results',
                              type: BrandButtonType.gold,
                              onPressed: _nextQuestion,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionButton({
    required SentimentTone tone,
    required String label,
    required Color color,
    required SentimentQuizItem currentItem,
  }) {
    final isSelected = _selectedTone == tone;
    final isCorrectTone = tone == currentItem.tone;

    Color buttonBg = AppColors.forest900.withValues(alpha: 0.6);
    Color borderCol = AppColors.creamBorder.withValues(alpha: 0.4);

    if (_hasAnswered) {
      if (isCorrectTone) {
        buttonBg = AppColors.semanticGreen.withValues(alpha: 0.3);
        borderCol = AppColors.semanticGreen;
      } else if (isSelected && !isCorrectTone) {
        buttonBg = AppColors.semanticRed.withValues(alpha: 0.3);
        borderCol = AppColors.semanticRed;
      }
    }

    Widget buttonChild = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: buttonBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderCol, width: isSelected ? 2 : 1),
      ),
      child: Text(
        label,
        style: AppTypography.labelBold.copyWith(
          color: Colors.white,
          fontSize: 15,
        ),
        textAlign: TextAlign.center,
      ),
    );

    if (_hasAnswered) {
      if (isCorrectTone) {
        buttonChild = buttonChild
            .animate(key: ValueKey('correct_$tone'))
            .scale(
              begin: const Offset(0.96, 0.96),
              end: const Offset(1.02, 1.02),
              duration: 300.ms,
              curve: Curves.easeOutBack,
            );
      } else if (isSelected && !isCorrectTone) {
        buttonChild = buttonChild
            .animate(key: ValueKey('incorrect_$tone'))
            .shake(duration: 400.ms, hz: 4, offset: const Offset(6, 0));
      }
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          'Option ${tone.index + 1} of 3: $label${isSelected ? ", Selected" : ""}',
      child: GestureDetector(
        onTap: () => _onOptionSelected(tone),
        child: buttonChild,
      ),
    );
  }
}
