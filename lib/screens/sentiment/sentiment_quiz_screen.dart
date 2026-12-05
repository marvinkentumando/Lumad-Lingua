import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:confetti/confetti.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/daily_quests_provider.dart';
import '../../models/daily_quest_model.dart';
import '../../utils/audio_helper.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/lumad_background.dart';

enum SentimentTone { positive, neutral, negative }

class SentimentQuizItem {
  final String mansakaText;
  final String englishTranslation;
  final SentimentTone tone;
  final String explanation;

  const SentimentQuizItem({
    required this.mansakaText,
    required this.englishTranslation,
    required this.tone,
    required this.explanation,
  });
}

class SentimentQuizScreen extends ConsumerStatefulWidget {
  const SentimentQuizScreen({super.key});

  @override
  ConsumerState<SentimentQuizScreen> createState() =>
      _SentimentQuizScreenState();
}

class _SentimentQuizScreenState extends ConsumerState<SentimentQuizScreen> {
  late final List<SentimentQuizItem> _quizItems;
  int _currentIndex = 0;
  int _score = 0;
  SentimentTone? _selectedTone;
  bool _hasAnswered = false;
  bool _isCompleted = false;
  bool _rewardGrantedThisSession = false;
  late ConfettiController _confettiController;

  static const List<SentimentQuizItem> _allQuestions = [
    SentimentQuizItem(
      mansakaText: 'Madyaw na masurom sang tanan sakop sang banwa!',
      englishTranslation: 'Good morning to everyone in the community!',
      tone: SentimentTone.positive,
      explanation:
          '"Madyaw" means good/blessed and conveys warm community goodwill.',
    ),
    SentimentQuizItem(
      mansakaText: 'Malipayon ako nga nakita ko kamo kuman na adlaw.',
      englishTranslation: 'I am joyful that I met you all today.',
      tone: SentimentTone.positive,
      explanation:
          '"Malipayon" expresses joy and happiness upon meeting others.',
    ),
    SentimentQuizItem(
      mansakaText: 'Mabudlay ang pagtuon apang madalag-on kita.',
      englishTranslation: 'Learning is difficult, but we will succeed.',
      tone: SentimentTone.positive,
      explanation: 'While acknowledging difficulty, "madalag-on" expresses uplifting hope & victory.',
    ),
    SentimentQuizItem(
      mansakaText: 'Matiwasay kag madyaw ang panginabuhi sang mga Lumad.',
      englishTranslation: 'Peaceful and good is the way of life of the Lumad.',
      tone: SentimentTone.positive,
      explanation: '"Matiwasay" means peaceful and serene, conveying harmony.',
    ),
    SentimentQuizItem(
      mansakaText: 'Hain ang dalan padulong sa sentro sang banwa?',
      englishTranslation: 'Where is the road heading towards the town center?',
      tone: SentimentTone.neutral,
      explanation: 'Asking for directions is a factual, objective question without emotional polarity.',
    ),
    SentimentQuizItem(
      mansakaText: 'Nagapuy-an ang aton mga apo sang duha ka siglo.',
      englishTranslation: 'Our ancestors lived here for two centuries.',
      tone: SentimentTone.neutral,
      explanation:
          'This is a historical statement stating facts about heritage.',
    ),
    SentimentQuizItem(
      mansakaText: 'Masakit ang ako ulo kag tiyan kuman.',
      englishTranslation: 'My head and stomach hurt right now.',
      tone: SentimentTone.negative,
      explanation: '"Masakit" indicates physical pain and discomfort.',
    ),
    SentimentQuizItem(
      mansakaText: 'Subo kaayo tungod sa pagkawala sang aton pananum.',
      englishTranslation: 'Very sad because of the loss of our crops.',
      tone: SentimentTone.negative,
      explanation: '"Subo" means sadness and grief over lost harvest.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
    final shuffled = List<SentimentQuizItem>.from(_allQuestions)..shuffle();
    _quizItems = shuffled.take(5).toList();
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
        AudioHelper.playSfx(AudioHelper.sfxSuccess);
      } else {
        AudioHelper.playSfx(AudioHelper.sfxError);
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

      // Award XP and daily quest progress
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

  @override
  Widget build(BuildContext context) {
    if (_isCompleted) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            'Sentiment Quiz Results',
            style: AppTypography.h2.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColors.forest700,
          elevation: 0,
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
                          Icons.emoji_emotions,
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
                          'You scored $_score of ${_quizItems.length} correct in Mansaka sentiment analysis.',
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
                                    ? '+50 XP • +10 Crystals Claimed! 💎'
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
                        const SizedBox(height: AppSpacing.lg),
                        BrandButton(
                          text: 'Back to Sentiment Tools',
                          type: BrandButtonType.gold,
                          onPressed: () => context.pop(),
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

    final currentItem = _quizItems[_currentIndex];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Sentiment Quiz',
          style: AppTypography.h2.copyWith(color: Colors.white),
        ),
        backgroundColor: AppColors.forest700,
        elevation: 0,
      ),
      body: LumadBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Progress Badge
                Center(
                  child: Container(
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
                      'Question ${_currentIndex + 1} of ${_quizItems.length}',
                      style: AppTypography.labelBold.copyWith(
                        color: AppColors.gold400,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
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
                            label: '😊 Positive (Good / Joyful)',
                            color: AppColors.semanticGreen,
                            currentItem: currentItem,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _buildOptionButton(
                            tone: SentimentTone.neutral,
                            label: '😐 Neutral (Factual / Objective)',
                            color: AppColors.gold500,
                            currentItem: currentItem,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _buildOptionButton(
                            tone: SentimentTone.negative,
                            label: '🙁 Negative (Sad / Difficult)',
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
                                  : 'See Results 🏆',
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

    return GestureDetector(
      onTap: () => _onOptionSelected(tone),
      child: AnimatedContainer(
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
      ),
    );
  }
}
