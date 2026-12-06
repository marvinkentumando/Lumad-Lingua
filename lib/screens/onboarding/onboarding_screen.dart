import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/constants.dart';
import '../../utils/app_localizations.dart';
import '../../providers/localization_provider.dart';
import '../../utils/audio_helper.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/lumad_background.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isPlayingAudio = false;

  Future<void> _completeOnboarding() async {
    HapticFeedback.mediumImpact();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_completed_onboarding', true);
    if (mounted) {
      context.go('/home');
    }
  }

  Future<void> _playFlashcardAudio(String? audioPath, String langCode) async {
    HapticFeedback.lightImpact();
    setState(() => _isPlayingAudio = true);

    if (audioPath != null) {
      await AudioHelper.playAudio(audioPath);
    } else {
      await AudioHelper.playAudio('greetings/madyaw_na_masurom.mp3');
    }

    await Future.delayed(const Duration(milliseconds: 1500));
    if (mounted) {
      setState(() => _isPlayingAudio = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${RegionalStrings.get(langCode, 'playingReferenceAudio')}: "Madyaw na masurom"',
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: AppColors.forestGreen,
        ),
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final langCode = ref.watch(localizationProvider);

    final List<Map<String, dynamic>> pages = [
      {
        'title': RegionalStrings.get(langCode, 'onboardingTitle1'),
        'description': RegionalStrings.get(langCode, 'onboardingDesc1'),
        'icon': 'school',
        'isFlashcard': false,
      },
      {
        'title': RegionalStrings.get(langCode, 'onboardingTitle2'),
        'description': RegionalStrings.get(langCode, 'onboardingDesc2'),
        'icon': 'record_voice_over',
        'isFlashcard': false,
      },
      {
        'title': RegionalStrings.get(langCode, 'onboardingTitle3'),
        'description': RegionalStrings.get(langCode, 'onboardingDesc3'),
        'icon': 'translate',
        'isFlashcard': true,
        'mansaka': 'Madyaw na masurom',
        'pronunciation': 'Mad-yaw na ma-su-rom',
        'translation': 'Good morning',
        'audioUrl': 'greetings/madyaw_na_masurom.mp3',
      },
      {
        'title': RegionalStrings.get(langCode, 'onboardingTitle4'),
        'description': RegionalStrings.get(langCode, 'onboardingDesc4'),
        'icon': 'emoji_events',
        'isFlashcard': false,
      },
    ];

    final isLastPage = _currentPage == pages.length - 1;

    return Scaffold(
      body: LumadBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                // Top navigation header (Back & Skip)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _currentPage > 0
                        ? Semantics(
                            button: true,
                            label: 'Previous onboarding step',
                            child: TextButton.icon(
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                _pageController.previousPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                              },
                              icon: const Icon(
                                Icons.arrow_back_ios_rounded,
                                size: 16,
                                color: AppColors.forestGreen,
                              ),
                              label: Text(
                                RegionalStrings.get(langCode, 'back'),
                                style: const TextStyle(
                                  color: AppColors.forestGreen,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                    TextButton(
                      onPressed: _completeOnboarding,
                      child: Text(
                        RegionalStrings.get(langCode, 'skip'),
                        style: const TextStyle(
                          color: AppColors.forest700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                // PageView
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: pages.length,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    itemBuilder: (context, index) {
                      final page = pages[index];
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            decoration: BoxDecoration(
                              color: AppColors.gold500.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              page['icon'] == 'school'
                                  ? Icons.school_rounded
                                  : page['icon'] == 'record_voice_over'
                                  ? Icons.record_voice_over_rounded
                                  : page['icon'] == 'translate'
                                  ? Icons.translate_rounded
                                  : Icons.emoji_events_rounded,
                              size: 72,
                              color: AppColors.gold500,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          Text(
                            page['title'],
                            style: AppTypography.h2.copyWith(
                              color: AppColors.forest900,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            page['description'],
                            style: AppTypography.bodyLarge.copyWith(
                              color: AppColors.forest800,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (page['isFlashcard'] == true) ...[
                            const SizedBox(height: AppSpacing.xl),
                            BrandCard(
                              child: Column(
                                children: [
                                  Text(
                                    page['mansaka'],
                                    style: AppTypography.h3.copyWith(
                                      color: AppColors.forest900,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    page['pronunciation'],
                                    style: AppTypography.body.copyWith(
                                      color: AppColors.forest700,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    page['translation'],
                                    style: AppTypography.bodyLarge.copyWith(
                                      color: AppColors.gold700,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  IconButton(
                                    onPressed: _isPlayingAudio
                                        ? null
                                        : () => _playFlashcardAudio(
                                            page['audioUrl'],
                                            langCode,
                                          ),
                                    icon: Icon(
                                      _isPlayingAudio
                                          ? Icons.volume_up
                                          : Icons.volume_up_outlined,
                                      color: AppColors.forestGreen,
                                      size: 32,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
                // Bottom Page Indicator and Action Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    pages.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _currentPage == index ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _currentPage == index
                            ? AppColors.gold500
                            : AppColors.creamBorder,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: AppButton(
                    text: isLastPage
                        ? RegionalStrings.get(langCode, 'getStarted')
                        : RegionalStrings.get(langCode, 'next'),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      if (isLastPage) {
                        _completeOnboarding();
                      } else {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
