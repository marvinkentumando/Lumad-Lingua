import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../utils/constants.dart';
import '../../utils/app_localizations.dart';
import '../../providers/localization_provider.dart';
import '../../models/sentiment_model.dart';
import '../../repositories/sentiment_repository.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/lumad_detail_navbar.dart';
import '../../widgets/common/guest_lock_dialog.dart';
import '../../providers/auth_provider.dart';

final sentimentRepositoryProvider = Provider<SentimentRepository>((ref) {
  return FirestoreSentimentRepository();
});

class SentimentScreen extends ConsumerStatefulWidget {
  const SentimentScreen({super.key});

  @override
  ConsumerState<SentimentScreen> createState() => _SentimentScreenState();
}

class _SentimentScreenState extends ConsumerState<SentimentScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authStateProvider).value;
      final isGuest = user == null || user.id == 'guest';
      if (isGuest && mounted) {
        showGuestLockDialog(
          context,
          title: 'Feature Locked for Guests',
          message: 'Sentiment Lab is reserved for registered learners. Sign in or register to analyze emotional tones and explore sentences!',
        );
        Navigator.of(context).pop();
      }
    });
  }

  final _textController = TextEditingController(
    text: 'Madyaw na masurom sang tanan sakop sang banwa!',
  );
  bool _isLoading = false;
  SentimentAnalysisResult? _result;

  final List<Map<String, String>> _presets = [
    {
      'label': 'Good Morning',
      'text': 'Madyaw na masurom sang tanan sakop sang banwa!',
      'translation': 'Good morning to everyone in the community!',
    },
    {
      'label': 'Happy to See You',
      'text': 'Malipayon ako nga nakita ko kamo.',
      'translation': 'I am happy to see you all.',
    },
    {
      'label': 'Overcoming Challenge',
      'text': 'Mabudlay ang pagtuon apang madalag-on kita.',
      'translation': 'Learning is difficult, but we will succeed.',
    },
  ];

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _analyzeText() async {
    final rawText = _textController.text.trim();
    if (rawText.isEmpty) return;

    final queryText = rawText.length > 500
        ? rawText.substring(0, 500)
        : rawText;

    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);
    final repo = ref.read(sentimentRepositoryProvider);

    try {
      final result = await repo.analyzeText(queryText);

      if (mounted) {
        setState(() {
          _result = result;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not check sentence emotion. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final langCode = ref.watch(localizationProvider);

    return Scaffold(
      appBar: LumadDetailNavbar(
        title: RegionalStrings.get(langCode, 'sentimentTitle'),
      ),
      body: LumadBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Friendly Info Banner
                BrandCard(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.emoji_emotions_outlined,
                        color: AppColors.gold500,
                        size: 36,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          RegionalStrings.get(langCode, 'sentimentSubtitle'),
                          style: AppTypography.bodyLarge.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Interactive Sentiment Quiz Banner
                Container(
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
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.psychology,
                          color: AppColors.gold500,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Sentiment Quiz',
                              style: AppTypography.h3.copyWith(
                                color: AppColors.forest900,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Recognize emotion & earn XP',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.forest800,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      BrandButton(
                        text: 'Play',
                        type: BrandButtonType.primary,
                        onPressed: () => context.push('/sentiment-quiz'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Preset Selector
                Text(
                  RegionalStrings.get(langCode, 'sampleExpressions'),
                  style: AppTypography.h3,
                ),
                const SizedBox(height: AppSpacing.xs),
                SizedBox(
                  height: 48,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _presets.length,
                    itemBuilder: (context, index) {
                      final preset = _presets[index];
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ActionChip(
                          label: Text(
                            preset['label']!,
                            style: AppTypography.labelBold.copyWith(
                              color: AppColors.textColor(context),
                              fontSize: 12,
                            ),
                          ),
                          backgroundColor: AppColors.cardColor(context),
                          side: BorderSide(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? AppColors.forest700
                                : AppColors.creamBorder,
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _textController.text = preset['text']!;
                            });
                          },
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Input Field
                Text(
                  RegionalStrings.get(langCode, 'mansakaTextInput'),
                  style: AppTypography.h3,
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _textController,
                  maxLines: 3,
                  style: AppTypography.bodyLarge.copyWith(
                    color: AppColors.textColor(context),
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Type or select a sample Mansaka sentence...',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                BrandButton(
                  text: RegionalStrings.get(langCode, 'submitSentiment'),
                  icon: Icons.psychology,
                  type: BrandButtonType.gold,
                  isLoading: _isLoading,
                  onPressed: _analyzeText,
                ),

                if (_result != null) ...[
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    RegionalStrings.get(langCode, 'emotionResult'),
                    style: AppTypography.h3,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  BrandCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                RegionalStrings.get(langCode, 'sentenceMood'),
                                style: AppTypography.labelBold.copyWith(
                                  color: Colors.white,
                                  fontSize: 16,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                                  _getSentimentEmoji(_result!.sentiment),
                                  style: const TextStyle(fontSize: 32),
                                )
                                .animate(key: ValueKey(_result!.sentiment))
                                .scale(
                                  duration: 400.ms,
                                  curve: Curves.elasticOut,
                                )
                                .then()
                                .animate(onPlay: (c) => c.repeat(reverse: true))
                                .slideY(begin: 0, end: -0.1, duration: 800.ms),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _getSentimentExplanation(_result!.sentiment),
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.creamBorder,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getSentimentEmoji(SentimentLabel label) {
    switch (label) {
      case SentimentLabel.positive:
        return '😊';
      case SentimentLabel.negative:
        return '😔';
      case SentimentLabel.neutral:
        return '😐';
    }
  }

  String _getSentimentExplanation(SentimentLabel label) {
    switch (label) {
      case SentimentLabel.positive:
        return 'This expression feels happy, warm, and full of joy!';
      case SentimentLabel.negative:
        return 'This expression feels serious, thoughtful, or challenging.';
      case SentimentLabel.neutral:
        return 'This expression feels calm, peaceful, and steady.';
    }
  }
}
