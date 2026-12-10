import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../utils/constants.dart';
import '../../utils/app_localizations.dart';
import '../../providers/localization_provider.dart';
import 'brand_button.dart';

class HomeFeatureSpotlightOverlay extends ConsumerStatefulWidget {
  final VoidCallback onFinished;

  const HomeFeatureSpotlightOverlay({
    super.key,
    required this.onFinished,
  });

  @override
  ConsumerState<HomeFeatureSpotlightOverlay> createState() =>
      _HomeFeatureSpotlightOverlayState();
}

class _HomeFeatureSpotlightOverlayState
    extends ConsumerState<HomeFeatureSpotlightOverlay> {
  int _currentStep = 0;
  final int _totalSteps = 3;

  void _nextStep() {
    HapticFeedback.selectionClick();
    if (_currentStep < _totalSteps - 1) {
      setState(() {
        _currentStep++;
      });
    } else {
      widget.onFinished();
    }
  }

  @override
  Widget build(BuildContext context) {
    final langCode = ref.watch(localizationProvider);

    // Dynamic steps describing the 3 core UI areas
    final spotlightSteps = [
      {
        'title': RegionalStrings.get(langCode, 'featureLearningPath'),
        'desc': RegionalStrings.get(langCode, 'featureLearningPathDesc'),
        'icon': Icons.school_rounded,
        'color': AppColors.gold500,
        'align': Alignment.topCenter,
        'targetHint': 'Top Unit Map Checkpoints',
        'arrowDirection': Icons.arrow_upward_rounded,
        'topPadding': 120.0,
      },
      {
        'title': 'Heart Stamina & Daily Streaks',
        'desc': 'Keep your daily practice streak burning and monitor your 5-heart stamina refills.',
        'icon': Icons.local_fire_department_rounded,
        'color': AppColors.semanticRed,
        'align': Alignment.topCenter,
        'targetHint': 'Top App Header Bar',
        'arrowDirection': Icons.arrow_upward_rounded,
        'topPadding': 40.0,
      },
      {
        'title': 'Navigation Bar',
        'desc': 'Seamlessly switch between Dictionary, Pronunciation Voice Lab, and PvP Arena.',
        'icon': Icons.explore_rounded,
        'color': AppColors.semanticBlue,
        'align': Alignment.bottomCenter,
        'targetHint': 'Bottom Navigation Tabs',
        'arrowDirection': Icons.arrow_downward_rounded,
        'topPadding': 0.0,
      },
    ];

    final currentData = spotlightSteps[_currentStep];
    final isLastStep = _currentStep == _totalSteps - 1;
    final isBottomTarget = _currentStep == 2;

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // Semi-transparent dimming background
          Positioned.fill(
            child: GestureDetector(
              onTap: _nextStep,
              child: Container(
                color: Colors.black.withValues(alpha: 0.78),
              ),
            ),
          ),

          // Target Spotlight Highlight & Tooltip Box
          Positioned.fill(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisAlignment: isBottomTarget
                      ? MainAxisAlignment.end
                      : MainAxisAlignment.start,
                  children: [
                    if (!isBottomTarget)
                      SizedBox(height: currentData['topPadding'] as double),

                    // Pointing Arrow Indicator
                    if (!isBottomTarget)
                      Icon(
                        currentData['arrowDirection'] as IconData,
                        size: 36,
                        color: currentData['color'] as Color,
                      ),

                    const SizedBox(height: AppSpacing.sm),

                    // Tooltip Card Container
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: AppColors.forest900,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: (currentData['color'] as Color).withValues(alpha: 0.8),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (currentData['color'] as Color).withValues(alpha: 0.3),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Header: Icon + Step Counter + Skip Button
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: (currentData['color'] as Color)
                                          .withValues(alpha: 0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      currentData['icon'] as IconData,
                                      color: currentData['color'] as Color,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Text(
                                    '${_currentStep + 1} / $_totalSteps',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.gold400,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              TextButton(
                                onPressed: widget.onFinished,
                                child: Text(
                                  RegionalStrings.get(langCode, 'skip'),
                                  style: AppTypography.labelBold.copyWith(
                                    color: AppColors.creamBorder,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // Title & Description
                          Text(
                            currentData['title'] as String,
                            style: AppTypography.h3.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            currentData['desc'] as String,
                            style: AppTypography.body.copyWith(
                              color: AppColors.creamBorder,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Step Indicators & Next Button
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: List.generate(_totalSteps, (idx) {
                                  return AnimatedContainer(
                                    duration: const Duration(milliseconds: 250),
                                    margin: const EdgeInsets.only(right: 4),
                                    width: _currentStep == idx ? 18 : 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: _currentStep == idx
                                          ? AppColors.gold500
                                          : AppColors.creamBorder.withValues(alpha: 0.4),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  );
                                }),
                              ),
                              SizedBox(
                                width: 120,
                                child: BrandButton(
                                  text: isLastStep
                                      ? RegionalStrings.get(langCode, 'getStarted')
                                      : RegionalStrings.get(langCode, 'next'),
                                  type: BrandButtonType.gold,
                                  onPressed: _nextStep,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    if (isBottomTarget) const SizedBox(height: AppSpacing.sm),

                    // Pointing Arrow for Bottom Target
                    if (isBottomTarget)
                      Icon(
                        currentData['arrowDirection'] as IconData,
                        size: 36,
                        color: currentData['color'] as Color,
                      ),

                    if (isBottomTarget) const SizedBox(height: 60.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
