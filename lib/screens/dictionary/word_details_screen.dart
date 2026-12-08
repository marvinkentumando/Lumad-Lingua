import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/vocabulary_model.dart';
import '../../models/daily_quest_model.dart';
import '../../utils/constants.dart';
import '../../providers/bookmarks_provider.dart';
import '../../providers/daily_quests_provider.dart';
import '../../providers/progress_provider.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/lumad_detail_navbar.dart';
import '../../widgets/audio/audio_player_widget.dart';

class WordDetailsScreen extends ConsumerStatefulWidget {
  final VocabularyModel? vocabulary;
  final List<VocabularyModel>? wordList;
  final int initialIndex;

  const WordDetailsScreen({
    super.key,
    this.vocabulary,
    this.wordList,
    this.initialIndex = 0,
  });

  @override
  ConsumerState<WordDetailsScreen> createState() => _WordDetailsScreenState();
}

class _WordDetailsScreenState extends ConsumerState<WordDetailsScreen> {
  late final PageController _pageController;
  late final List<VocabularyModel> _effectiveList;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    if (widget.wordList != null && widget.wordList!.isNotEmpty) {
      _effectiveList = widget.wordList!;
      _currentIndex = widget.initialIndex.clamp(0, _effectiveList.length - 1);
    } else if (widget.vocabulary != null) {
      _effectiveList = [widget.vocabulary!];
      _currentIndex = 0;
    } else {
      _effectiveList = [];
      _currentIndex = 0;
    }
    _pageController = PageController(initialPage: _currentIndex);

    // Increment dictionary exploration daily quest & achievement progress
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(dailyQuestsProvider.notifier)
          .incrementProgress(QuestType.dictionary);
      ref
          .read(userProgressNotifierProvider.notifier)
          .incrementDictionarySearch();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_effectiveList.isEmpty) {
      return Scaffold(
        appBar: const LumadDetailNavbar(title: 'Word Details'),
        body: const LumadBackground(
          child: Center(child: Text('No word details found.')),
        ),
      );
    }

    ref.watch(bookmarksProvider);
    final currentWord = _effectiveList[_currentIndex];
    final isBookmarked = ref
        .read(bookmarksProvider.notifier)
        .isBookmarked(currentWord);

    return Scaffold(
      appBar: LumadDetailNavbar(
        title: currentWord.headword,
        subtitle: currentWord.partOfSpeech.isNotEmpty
            ? '${currentWord.partOfSpeech}${_effectiveList.length > 1 ? " • ${_currentIndex + 1}/${_effectiveList.length}" : ""}'
            : null,
        actions: [
          IconButton(
            icon: Icon(
              isBookmarked ? Icons.bookmark : Icons.bookmark_border,
              color: isBookmarked ? AppColors.gold500 : Colors.white,
            ),
            tooltip: isBookmarked ? 'Remove Bookmark' : 'Save Bookmark',
            onPressed: () async {
              final nowSaved = await ref
                  .read(bookmarksProvider.notifier)
                  .toggleBookmark(currentWord);
              if (context.mounted) {
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      nowSaved
                          ? 'Saved "${currentWord.headword}" to study bookmarks!'
                          : 'Removed "${currentWord.headword}" from bookmarks.',
                    ),
                    duration: const Duration(seconds: 1),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: LumadBackground(
        child: PageView.builder(
          controller: _pageController,
          itemCount: _effectiveList.length,
          onPageChanged: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          itemBuilder: (context, index) {
            final vocabulary = _effectiveList[index];
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero Ancestral Gold Headword Banner
                  BrandCard(
                    backgroundColor: AppColors.gold500,
                    child: DefaultTextStyle(
                      style: const TextStyle(color: AppColors.forest900),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  vocabulary.headword,
                                  style: AppTypography.flashcard.copyWith(
                                    color: AppColors.forest900,
                                    fontSize: 32,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.forest900,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.chip,
                                  ),
                                ),
                                child: Text(
                                  vocabulary.partOfSpeech.toUpperCase(),
                                  style: AppTypography.labelBold.copyWith(
                                    color: AppColors.gold500,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (vocabulary.pronunciation != null &&
                              vocabulary.pronunciation!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              '[ ${vocabulary.pronunciation} ]',
                              style: AppTypography.phoneticGuide.copyWith(
                                color: AppColors.forest900,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Translation: "${vocabulary.translation}"',
                            style: AppTypography.h3.copyWith(
                              color: AppColors.forest900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  Text(
                    'Reference Audio',
                    style: AppTypography.h3.copyWith(
                      color: AppColors.textColor(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AudioPlayerWidget(
                    key: ValueKey('audio_${vocabulary.id}_$index'),
                    audioUrl: vocabulary.audioUrl,
                    title: vocabulary.headword,
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Example Usages
                  Text(
                    vocabulary.examples.length > 1
                        ? 'Example Usages (${vocabulary.examples.length})'
                        : 'Example Usage',
                    style: AppTypography.h3.copyWith(
                      color: AppColors.textColor(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ...vocabulary.examples.asMap().entries.map((entry) {
                    final exIndex = entry.key;
                    final ex = entry.value;
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: exIndex < vocabulary.examples.length - 1
                            ? AppSpacing.md
                            : 0,
                      ),
                      child: Container(
                        padding: const EdgeInsets.only(left: AppSpacing.md),
                        decoration: const BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: AppColors.gold500,
                              width: 4.0,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '"${ex.mansaka}"',
                              style: AppTypography.bodyLarge.copyWith(
                                color: AppColors.textColor(context),
                                fontStyle: FontStyle.italic,
                                fontSize: 16,
                              ),
                            ),
                            if (ex.english.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                ex.english,
                                style: AppTypography.body.copyWith(
                                  color: AppColors.subtitleColor(context),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
