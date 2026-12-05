import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../utils/constants.dart';
import '../../utils/app_localizations.dart';
import '../../providers/localization_provider.dart';
import 'brand_button.dart';
import 'brand_card.dart';

class HomeWalkthroughDialog extends ConsumerStatefulWidget {
  final VoidCallback onFinished;

  const HomeWalkthroughDialog({super.key, required this.onFinished});

  @override
  ConsumerState<HomeWalkthroughDialog> createState() =>
      _HomeWalkthroughDialogState();
}

class _HomeWalkthroughDialogState extends ConsumerState<HomeWalkthroughDialog> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final int _totalPages = 4;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    HapticFeedback.selectionClick();
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      widget.onFinished();
    }
  }

  @override
  Widget build(BuildContext context) {
    final langCode = ref.watch(localizationProvider);

    final steps = [
      {
        'icon': Icons.school,
        'titleKey': 'featureLearningPath',
        'descKey': 'featureLearningPathDesc',
        'color': AppColors.gold500,
      },
      {
        'icon': Icons.menu_book,
        'titleKey': 'featureDictionary',
        'descKey': 'featureDictionaryDesc',
        'color': AppColors.forest500,
      },
      {
        'icon': Icons.mic,
        'titleKey': 'featurePronunciation',
        'descKey': 'featurePronunciationDesc',
        'color': AppColors.semanticRed,
      },
      {
        'icon': Icons.sports_kabaddi,
        'titleKey': 'featureArena',
        'descKey': 'featureArenaDesc',
        'color': AppColors.semanticBlue,
      },
    ];

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      child: BrandCard(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          constraints: const BoxConstraints(maxWidth: 400, maxHeight: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header & Skip
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    RegionalStrings.get(langCode, 'walkthroughTitle'),
                    style: AppTypography.h3.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      widget.onFinished();
                    },
                    child: Text(
                      RegionalStrings.get(langCode, 'skip'),
                      style: AppTypography.labelBold.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                RegionalStrings.get(langCode, 'walkthroughSubtitle'),
                style: AppTypography.caption.copyWith(
                  color: AppColors.creamBorder,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),

              // PageView for steps
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _totalPages,
                  onPageChanged: (idx) => setState(() => _currentPage = idx),
                  itemBuilder: (context, index) {
                    final step = steps[index];
                    final icon = step['icon'] as IconData;
                    final color = step['color'] as Color;
                    final title = RegionalStrings.get(
                      langCode,
                      step['titleKey'] as String,
                    );
                    final desc = RegionalStrings.get(
                      langCode,
                      step['descKey'] as String,
                    );

                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            border: Border.all(color: color, width: 2),
                          ),
                          child: Icon(icon, size: 48, color: color),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          title,
                          style: AppTypography.h2.copyWith(color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          desc,
                          style: AppTypography.body.copyWith(
                            color: AppColors.creamBorder,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Page indicators & Next Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: List.generate(_totalPages, (idx) {
                      return Container(
                        margin: const EdgeInsets.only(right: 4),
                        width: _currentPage == idx ? 16 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == idx
                              ? AppColors.gold500
                              : AppColors.creamBorder.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  SizedBox(
                    width: 140,
                    child: BrandButton(
                      text: _currentPage == _totalPages - 1
                          ? RegionalStrings.get(langCode, 'getStarted')
                          : RegionalStrings.get(langCode, 'next'),
                      type: BrandButtonType.gold,
                      onPressed: _nextPage,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
