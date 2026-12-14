import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../utils/constants.dart';
import '../../models/duel_model.dart';
import '../../models/daily_quest_model.dart';
import '../../models/route_args.dart';
import '../../providers/daily_quests_provider.dart';
import '../../providers/notification_history_provider.dart';
import '../../providers/progress_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/duel_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/arena/vs_splash_overlay.dart';
import '../../widgets/arena/tug_of_war_bar.dart';
import '../../widgets/arena/slash_effect_overlay.dart';
import '../../providers/localization_provider.dart';
import '../../utils/app_localizations.dart';
import '../../utils/audio_helper.dart';

class DuelBattleScreen extends ConsumerStatefulWidget {
  final String sessionId;
  final DuelBattleArgs args;

  DuelBattleScreen({super.key, String? sessionId, DuelBattleArgs? args})
    : args = args ?? DuelBattleArgs(sessionId: sessionId ?? ''),
      sessionId = sessionId ?? args?.sessionId ?? '';

  @override
  ConsumerState<DuelBattleScreen> createState() => _DuelBattleScreenState();
}

class _DuelBattleScreenState extends ConsumerState<DuelBattleScreen> {
  Timer? _timer;
  int _timeLeft = 10;
  int _startTimeMs = 0;
  bool _hasAnswered = false;
  bool _isSubmitting = false;
  int? _selectedOption;
  int _lastRound = -1;

  bool _showVsSplash = true;
  bool _showSlashEffect = false;
  String _slashTitle = 'SPEED STREAK! ⚡';
  String _slashSubtitle = 'Lightning Fast Strike! Extra Momentum!';
  int _speedStreakCount = 0;

  @override
  void initState() {
    super.initState();
    _startRoundTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<bool> _confirmForfeitMatch() async {
    final langCode = ref.read(localizationProvider);
    final session = ref.read(duelSessionStreamProvider(widget.sessionId)).value;
    if (session == null || session.status == 'completed') return true;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.forest800,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        title: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.semanticRed,
              size: 28,
            ),
            const SizedBox(width: 8),
            Text(
              RegionalStrings.get(langCode, 'forfeitBattle'),
              style: AppTypography.h3.copyWith(color: Colors.white),
            ),
          ],
        ),
        content: Text(
          RegionalStrings.get(langCode, 'forfeitMessage'),
          style: AppTypography.body.copyWith(color: AppColors.creamBorder),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              RegionalStrings.get(langCode, 'stayAndFight'),
              style: AppTypography.body.copyWith(color: AppColors.creamText3),
            ),
          ),
          BrandButton(
            text: RegionalStrings.get(langCode, 'forfeitMatch'),
            type: BrandButtonType.primary,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );

    return confirm ?? false;
  }

  void _startRoundTimer() {
    _timer?.cancel();
    setState(() {
      _timeLeft = 10;
      _hasAnswered = false;
      _isSubmitting = false;
      _selectedOption = null;
    });
    _startTimeMs = DateTime.now().millisecondsSinceEpoch;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_timeLeft > 1) {
        setState(() => _timeLeft--);
      } else {
        _timer?.cancel();
        if (!_hasAnswered) {
          _submitAnswer(-1, false); // Time out
        }
      }
    });
  }

  Future<void> _submitAnswer(int optionIndex, bool isCorrect) async {
    if (_hasAnswered || _isSubmitting) return;
    _isSubmitting = true;

    _timer?.cancel();
    HapticFeedback.mediumImpact();

    final responseTimeMs = DateTime.now().millisecondsSinceEpoch - _startTimeMs;
    final langCode = ref.read(localizationProvider);

    setState(() {
      _hasAnswered = true;
      _selectedOption = optionIndex;
    });

    if (isCorrect) {
      AudioHelper.playSfx(
        AudioHelper.sfxCorrect,
        enabled: ref.read(soundEffectsProvider),
      );
      if (responseTimeMs < 3500) {
        _speedStreakCount++;
        _slashTitle = _speedStreakCount > 1
            ? '${_speedStreakCount}x ${RegionalStrings.get(langCode, 'speedStreak')}'
            : RegionalStrings.get(langCode, 'lightningStrike');
        _slashSubtitle = RegionalStrings.get(langCode, 'speedBonusAwarded');
        _showSlashEffect = true;
        HapticFeedback.heavyImpact();
      }
    } else {
      AudioHelper.playSfx(
        AudioHelper.sfxError,
        enabled: ref.read(soundEffectsProvider),
      );
      _speedStreakCount = 0;
    }

    final service = ref.read(duelServiceProvider);
    final user = ref.read(authStateProvider).value;
    final session = ref.read(duelSessionStreamProvider(widget.sessionId)).value;

    final isPlayer1 = session?.player1Id == user?.id;
    final currentRound = session?.currentRound ?? 0;

    await service.submitRoundAnswer(
      sessionId: widget.sessionId,
      isPlayer1: isPlayer1,
      isCorrect: isCorrect,
      responseTimeMs: responseTimeMs,
      currentRound: currentRound,
    );

    // Pause 1.5s then advance or conclude
    await Future.delayed(const Duration(milliseconds: 1500));

    if (!mounted) return;

    final totalQuestions = session?.questions.length ?? 5;
    if (currentRound + 1 >= totalQuestions) {
      _finishMatch(session, isPlayer1);
    } else {
      _startRoundTimer();
    }
  }

  Future<void> _finishMatch(DuelSessionModel? session, bool isPlayer1) async {
    final langCode = ref.read(localizationProvider);
    final user = ref.read(authStateProvider).value;
    final service = ref.read(duelServiceProvider);

    // Complete match authoritatively via server-side transaction (H7)
    final updatedSession = await service.completeMatch(
      sessionId: widget.sessionId,
    );

    final p1Score = updatedSession?.player1Score ?? session?.player1Score ?? 0;
    final p2Score = updatedSession?.player2Score ?? session?.player2Score ?? 0;
    final myScore = isPlayer1 ? p1Score : p2Score;
    final rivalScore = isPlayer1 ? p2Score : p1Score;

    // Check if current user is the authoritative winner (not a draw)
    final isWinner =
        updatedSession?.winnerId == user?.id ||
        (updatedSession?.winnerId != 'DRAW' && myScore > rivalScore);

    if (isWinner && user != null) {
      final authNotifier = ref.read(authStateProvider.notifier);
      authNotifier.grantRewards(xp: 150, crystals: 25);
      ref.read(userProgressNotifierProvider.notifier).incrementDuelWon();
    }

    ref.read(dailyQuestsProvider.notifier).incrementProgress(QuestType.duel);

    ref.read(notificationHistoryProvider.notifier).addDuelNotification(
      title: isWinner ? 'Duel Victory! ⚔️' : 'Duel Completed! ⚔️',
      message: isWinner
          ? 'You won the PvP vocabulary duel! Earned +150 XP & +25 Crystals.'
          : 'You completed a vocabulary duel. Keep practicing to take the win next time!',
    );

    if (mounted) {
      HapticFeedback.heavyImpact();
      AudioHelper.playSfx(
        isWinner ? AudioHelper.sfxSuccess : AudioHelper.sfxError,
        enabled: ref.read(soundEffectsProvider),
      );
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.forest800,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.modal),
          ),
          title: Row(
            children: [
              Icon(
                isWinner ? Icons.emoji_events : Icons.sentiment_dissatisfied,
                color: isWinner ? AppColors.gold500 : Colors.grey,
                size: 32,
              ),
              const SizedBox(width: 8),
              Text(
                isWinner
                    ? RegionalStrings.get(langCode, 'victory')
                    : RegionalStrings.get(langCode, 'defeat'),
                style: AppTypography.h2.copyWith(
                  color: isWinner ? AppColors.gold500 : Colors.grey,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isWinner
                    ? RegionalStrings.get(langCode, 'victoryDesc')
                    : RegionalStrings.get(langCode, 'defeatDesc'),
                style: AppTypography.body.copyWith(
                  color: AppColors.creamBorder,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.gold500.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.gold500),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          RegionalStrings.get(langCode, 'yourScore'),
                          style: AppTypography.labelBold.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '$myScore ${RegionalStrings.get(langCode, 'pts')}',
                          style: AppTypography.labelBold.copyWith(
                            color: AppColors.semanticGreen,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          RegionalStrings.get(langCode, 'rivalScore'),
                          style: AppTypography.labelBold.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                        Text(
                          '$rivalScore ${RegionalStrings.get(langCode, 'pts')}',
                          style: AppTypography.labelBold.copyWith(
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            Builder(
              builder: (context) {
                final isLoadingRematch = ValueNotifier<bool>(false);
                return ValueListenableBuilder<bool>(
                  valueListenable: isLoadingRematch,
                  builder: (context, isLoading, child) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BrandButton(
                          text: isLoading
                              ? 'Starting Rematch...'
                              : RegionalStrings.get(langCode, 'requestRematch'),
                          type: BrandButtonType.gold,
                          onPressed: isLoading
                              ? null
                              : () async {
                                  isLoadingRematch.value = true;
                                  _timer?.cancel();

                                  final service = ref.read(duelServiceProvider);
                                  final user = ref
                                      .read(authStateProvider)
                                      .value;
                                  final userName = user?.name ?? 'Learner';

                                  final newSessionId = await service
                                      .requestRematch(
                                        previousSessionId: widget.sessionId,
                                        userName: userName,
                                      );

                                  if (!context.mounted) return;
                                  Navigator.of(context).pop();
                                  context.pushReplacement(
                                    '/arena/battle',
                                    extra: DuelBattleArgs(
                                      sessionId: newSessionId,
                                    ),
                                  );
                                },
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Expanded(
                              child: BrandButton(
                                text: RegionalStrings.get(
                                  langCode,
                                  'arenaLobby',
                                ),
                                type: BrandButtonType.secondary,
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  context.go('/arena');
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: BrandButton(
                                text: RegionalStrings.get(
                                  langCode,
                                  'backToHome',
                                ),
                                type: BrandButtonType.secondary,
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  context.go('/home');
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final langCode = ref.watch(localizationProvider);
    final sessionAsync = ref.watch(duelSessionStreamProvider(widget.sessionId));

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _confirmForfeitMatch();
        if (shouldPop && mounted && context.mounted) {
          _timer?.cancel();
          context.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            RegionalStrings.get(langCode, 'battleArena'),
            style: AppTypography.h3.copyWith(
              color: AppColors.headerColor(context),
            ),
          ),
          automaticallyImplyLeading: false,
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        extendBodyBehindAppBar: true,
        body: LumadBackground(
          child: sessionAsync.when(
            data: (session) {
              if (session == null) {
                return Center(
                  child: Text(
                    RegionalStrings.get(langCode, 'sessionNotFound'),
                    style: AppTypography.body,
                  ),
                );
              }

              final user = ref.watch(authStateProvider).value;
              final isPlayer1 = session.player1Id == user?.id;

              final myName = isPlayer1
                  ? session.player1Name
                  : (session.player2Name ?? 'You');
              final myHp = isPlayer1 ? session.player1Hp : session.player2Hp;
              final myScore = isPlayer1
                  ? session.player1Score
                  : session.player2Score;

              final rivalName = isPlayer1
                  ? (session.player2Name ?? 'Rival Learner')
                  : session.player1Name;
              final rivalHp = isPlayer1 ? session.player2Hp : session.player1Hp;
              final rivalScore = isPlayer1
                  ? session.player2Score
                  : session.player1Score;

              final currentRound = session.currentRound.clamp(
                0,
                session.questions.isEmpty ? 0 : session.questions.length - 1,
              );

              if (_lastRound != currentRound) {
                _lastRound = currentRound;
                if (_hasAnswered || _selectedOption != null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() {
                        _hasAnswered = false;
                        _selectedOption = null;
                      });
                    }
                  });
                }
              }

              final question = session.questions.isNotEmpty
                  ? session.questions[currentRound]
                  : null;

              return Stack(
                children: [
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        children: [
                          // Real-Time Tug-of-War Score & HP Bar
                          DuelTugOfWarBar(
                            player1Name: myName,
                            player1Score: myScore,
                            player1Hp: myHp,
                            player2Name: rivalName,
                            player2Score: rivalScore,
                            player2Hp: rivalHp,
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // Round Timer & Counter
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${RegionalStrings.get(langCode, 'roundOf')} ${currentRound + 1} of ${session.questions.length}',
                                style: AppTypography.labelBold.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _timeLeft <= 3
                                      ? AppColors.semanticRed
                                      : AppColors.gold500,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.chip,
                                  ),
                                ),
                                child: Text(
                                  '00:${_timeLeft.toString().padLeft(2, '0')}',
                                  style: AppTypography.labelBold.copyWith(
                                    color: AppColors.forest900,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (rivalName.contains('Bot') && !_hasAnswered) ...[
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  '🤖',
                                  style: TextStyle(fontSize: 13),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  RegionalStrings.get(langCode, 'aiBotThinking'),
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.gold500,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),

                          // Trivia Question Card
                          if (question != null) ...[
                            AppCard(
                              child: SizedBox(
                                width: double.infinity,
                                child: Column(
                                  children: [
                                    Text(
                                      question.questionText,
                                      style: AppTypography.h2.copyWith(
                                        color: Colors.white,
                                        fontSize: 20,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            // Options Grid/List
                            Expanded(
                              child: ListView.separated(
                                itemCount: question.options.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final option = question.options[index];
                                  final isCorrect =
                                      index == question.correctOptionIndex;
                                  final isSelected = _selectedOption == index;

                                  Color optionColor = AppColors.forest800;
                                  if (_hasAnswered) {
                                    if (isSelected) {
                                      optionColor = isCorrect
                                          ? AppColors.semanticGreen
                                          : AppColors.semanticRed;
                                    } else if (isCorrect) {
                                      optionColor = AppColors.semanticGreen
                                          .withValues(alpha: 0.3);
                                    }
                                  }

                                  Widget optionCard = Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: optionColor,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.card,
                                      ),
                                      border: Border.all(
                                        color: isSelected
                                            ? AppColors.gold500
                                            : AppColors.forest700,
                                        width: 2,
                                      ),
                                    ),
                                    child: Text(
                                      option,
                                      style: AppTypography.bodyLarge.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  );

                                  if (_hasAnswered && isSelected) {
                                    if (isCorrect) {
                                      optionCard = optionCard.animate().scale(
                                        begin: const Offset(0.96, 0.96),
                                        end: const Offset(1.03, 1.03),
                                        duration: 250.ms,
                                        curve: Curves.easeOutBack,
                                      );
                                    } else {
                                      optionCard = optionCard.animate().shake(
                                        hz: 4,
                                        offset: const Offset(6, 0),
                                        duration: 350.ms,
                                      );
                                    }
                                  }

                                  return InkWell(
                                    onTap: _hasAnswered
                                        ? null
                                        : () => _submitAnswer(index, isCorrect),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.card,
                                    ),
                                    child: optionCard,
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Speed Streak Slash Effect Overlay
                  if (_showSlashEffect)
                    SlashEffectOverlay(
                      title: _slashTitle,
                      subtitle: _slashSubtitle,
                      onFinished: () {
                        if (mounted) {
                          setState(() => _showSlashEffect = false);
                        }
                      },
                    ),

                  // Dramatic VS Splash Overlay on Match Start
                  if (_showVsSplash)
                    DuelVsSplashOverlay(
                      player1Name: myName,
                      player2Name: rivalName,
                      onDismissed: () {
                        if (mounted) {
                          setState(() => _showVsSplash = false);
                        }
                      },
                    ),
                ],
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.gold500),
            ),
            error: (e, _) => Center(
              child: Text('Battle stream error: $e', style: AppTypography.body),
            ),
          ),
        ),
      ),
    );
  }
}
