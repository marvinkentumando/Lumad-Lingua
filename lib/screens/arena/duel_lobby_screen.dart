import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../utils/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/duel_provider.dart';
import '../../models/duel_model.dart';
import '../../models/route_args.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/guest_lock_dialog.dart';
import '../../widgets/arena/radar_scanner_widget.dart';
import '../../providers/localization_provider.dart';
import '../../utils/app_localizations.dart';

class DuelLobbyScreen extends ConsumerStatefulWidget {
  const DuelLobbyScreen({super.key});

  @override
  ConsumerState<DuelLobbyScreen> createState() => _DuelLobbyScreenState();
}

class _DuelLobbyScreenState extends ConsumerState<DuelLobbyScreen> {
  bool _isSearching = false;
  int _searchTimeLeft = 20;
  Timer? _searchTimer;
  StreamSubscription<DuelSessionModel?>? _sessionSubscription;
  String? _currentWaitingSessionId;

  @override
  void deactivate() {
    _sessionSubscription?.cancel();
    super.deactivate();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _sessionSubscription?.cancel();
    _cleanupWaitingSession();
    super.dispose();
  }

  Future<void> _cleanupWaitingSession() async {
    if (_currentWaitingSessionId != null) {
      final sessionId = _currentWaitingSessionId!;
      _currentWaitingSessionId = null;
      try {
        final service = ref.read(duelServiceProvider);
        await service.cancelWaitingSession(sessionId);
      } catch (_) {}
    }
  }

  void _cancelMatchmaking() {
    _searchTimer?.cancel();
    _sessionSubscription?.cancel();
    _cleanupWaitingSession();
    if (mounted) {
      setState(() {
        _isSearching = false;
        _searchTimeLeft = 20;
      });
    }
  }

  Future<void> _startMatchmaking() async {
    final langCode = ref.read(localizationProvider);
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      showGuestLockDialog(
        context,
        title: RegionalStrings.get(langCode, 'arenaLocked'),
        message: RegionalStrings.get(langCode, 'arenaLockedMessage'),
      );
      return;
    }

    _cancelMatchmaking();

    setState(() {
      _isSearching = true;
      _searchTimeLeft = 20;
    });

    final userName = user.name;
    final service = ref.read(duelServiceProvider);

    try {
      final existingSessionId = await service.findExistingHumanMatch(
        userName: userName,
      );
      if (existingSessionId != null && mounted) {
        setState(() => _isSearching = false);
        context.push(
          '/arena/battle',
          extra: DuelBattleArgs(sessionId: existingSessionId),
        );
        return;
      }

      final sessionId = await service.createWaitingSession(userName: userName);
      _currentWaitingSessionId = sessionId;

      _sessionSubscription = service.watchDuelSession(sessionId).listen((
        session,
      ) {
        if (session != null &&
            session.status == 'active' &&
            session.player2Id != null &&
            session.player2Id != 'bot_ai') {
          _searchTimer?.cancel();
          _sessionSubscription?.cancel();
          _currentWaitingSessionId = null;
          if (mounted) {
            setState(() => _isSearching = false);
            context.push(
              '/arena/battle',
              extra: DuelBattleArgs(sessionId: session.id),
            );
          }
        }
      });

      _searchTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (_searchTimeLeft > 1) {
          setState(() => _searchTimeLeft--);
        } else {
          timer.cancel();
          _onMatchmakingTimeout();
        }
      });
    } catch (e) {
      _cancelMatchmaking();
    }
  }

  Future<void> _onMatchmakingTimeout() async {
    _searchTimer?.cancel();
    _sessionSubscription?.cancel();
    await _cleanupWaitingSession();

    if (mounted) {
      setState(() => _isSearching = false);
      _showNoOpponentDialog();
    }
  }

  void _showCreateRoomModal() async {
    final langCode = ref.read(localizationProvider);
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      showGuestLockDialog(
        context,
        title: RegionalStrings.get(langCode, 'arenaLocked'),
        message: RegionalStrings.get(langCode, 'arenaLockedMessage'),
      );
      return;
    }
    final userName = user.name;
    final service = ref.read(duelServiceProvider);

    final roomInfo = await service.createPrivateRoomSession(userName: userName);
    final sessionId = roomInfo['sessionId']!;
    final roomCode = roomInfo['roomCode']!;
    _currentWaitingSessionId = sessionId;

    if (!mounted) return;

    StreamSubscription<DuelSessionModel?>? roomSub;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardColor(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.modal),
      ),
      builder: (modalContext) {
        final router = GoRouter.of(context);
        roomSub = service.watchDuelSession(sessionId).listen((session) {
          if (session != null &&
              session.status == 'active' &&
              session.player2Id != null) {
            roomSub?.cancel();
            _currentWaitingSessionId = null;
            if (modalContext.mounted) {
              Navigator.of(modalContext).pop();
              router.push(
                '/arena/battle',
                extra: DuelBattleArgs(sessionId: session.id),
              );
            }
          }
        });

        return Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    RegionalStrings.get(langCode, 'privateFriendRoomCode'),
                    style: AppTypography.h3.copyWith(color: Colors.white),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.creamBorder),
                    onPressed: () {
                      roomSub?.cancel();
                      _cleanupWaitingSession();
                      Navigator.of(modalContext).pop();
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                RegionalStrings.get(langCode, 'shareCodeDesc'),
                style: AppTypography.body.copyWith(
                  color: AppColors.creamBorder,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: roomCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${RegionalStrings.get(langCode, 'roomCodeCopied')} "$roomCode"',
                      ),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.gold500.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.gold500, width: 2.0),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        roomCode,
                        style: AppTypography.h1ExtraBold.copyWith(
                          color: AppColors.gold400,
                          letterSpacing: 3.0,
                          fontSize: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(
                        Icons.copy,
                        color: AppColors.gold400,
                        size: 24,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.gold500,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    RegionalStrings.get(langCode, 'waitingForClassmate'),
                    style: AppTypography.caption.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ).then((_) {
      roomSub?.cancel();
    });
  }

  void _showJoinRoomModal() {
    final langCode = ref.read(localizationProvider);
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      showGuestLockDialog(
        context,
        title: RegionalStrings.get(langCode, 'arenaLocked'),
        message: RegionalStrings.get(langCode, 'arenaLockedMessage'),
      );
      return;
    }
    final codeController = TextEditingController();
    bool isJoining = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardColor(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.modal),
      ),
      builder: (modalContext) => StatefulBuilder(
        builder: (modalContext, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            top: AppSpacing.lg,
            bottom:
                MediaQuery.of(modalContext).viewInsets.bottom + AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                RegionalStrings.get(langCode, 'enterFriendRoomCode'),
                style: AppTypography.h3.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 4),
              Text(
                RegionalStrings.get(langCode, 'enterRoomCodeInstruction'),
                style: AppTypography.body.copyWith(
                  color: AppColors.creamBorder,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: codeController,
                textCapitalization: TextCapitalization.characters,
                style: AppTypography.h2.copyWith(
                  color: AppColors.gold400,
                  letterSpacing: 2.0,
                ),
                decoration: InputDecoration(
                  hintText: 'DUEL-123',
                  hintStyle: AppTypography.h2.copyWith(
                    color: AppColors.creamText3,
                  ),
                  filled: true,
                  fillColor: AppColors.forest800,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button),
                    borderSide: const BorderSide(color: AppColors.gold500),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () async {
                    final data = await Clipboard.getData(Clipboard.kTextPlain);
                    if (data?.text != null && data!.text!.isNotEmpty) {
                      codeController.text = data.text!.trim().toUpperCase();
                      setModalState(() {});
                    }
                  },
                  icon: const Icon(
                    Icons.paste,
                    size: 16,
                    color: AppColors.gold400,
                  ),
                  label: Text(
                    'Paste from Clipboard',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.gold400,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              BrandButton(
                text: RegionalStrings.get(langCode, 'joinRoomAndStartDuel'),
                type: BrandButtonType.gold,
                isLoading: isJoining,
                onPressed: () async {
                  final code = codeController.text.trim();
                  if (code.isEmpty) return;

                  setModalState(() => isJoining = true);
                  final user = ref.read(authStateProvider).value;
                  final userName = user?.name ?? 'Learner';
                  final service = ref.read(duelServiceProvider);

                  try {
                    final router = GoRouter.of(context);
                    final sessionId = await service.joinRoomByCode(
                      roomCode: code,
                      userName: userName,
                    );
                    if (modalContext.mounted) {
                      Navigator.of(modalContext).pop();
                      router.push(
                        '/arena/battle',
                        extra: DuelBattleArgs(sessionId: sessionId),
                      );
                    }
                  } catch (e) {
                    setModalState(() => isJoining = false);
                    if (modalContext.mounted) {
                      ScaffoldMessenger.of(modalContext).showSnackBar(
                        SnackBar(
                          content: Text(
                            e.toString().replaceFirst('Exception: ', ''),
                          ),
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showNoOpponentDialog() {
    final langCode = ref.read(localizationProvider);
    final user = ref.read(authStateProvider).value;
    final userName = user?.name ?? 'Learner';
    final service = ref.read(duelServiceProvider);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.cardColor(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        title: Row(
          children: [
            const Icon(Icons.group_off, color: AppColors.gold500, size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                RegionalStrings.get(langCode, 'noOpponentFound'),
                style: AppTypography.h3.copyWith(
                  color: AppColors.textColor(context),
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              RegionalStrings.get(langCode, 'noHumanPlayersFound'),
              style: AppTypography.bodyLarge.copyWith(
                color: AppColors.textColor(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              RegionalStrings.get(langCode, 'playAiRivalPrompt'),
              style: AppTypography.body.copyWith(
                color: AppColors.subtitleColor(context),
              ),
            ),
          ],
        ),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BrandButton(
                text: RegionalStrings.get(langCode, 'playAgainstAiRival'),
                icon: Icons.smart_toy,
                type: BrandButtonType.gold,
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _showAiDifficultySelector(context, userName, service);
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              BrandButton(
                text: RegionalStrings.get(langCode, 'searchAgain'),
                icon: Icons.refresh,
                type: BrandButtonType.secondary,
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _startMatchmaking();
                },
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(
                  RegionalStrings.get(langCode, 'close'),
                  style: AppTypography.body.copyWith(
                    color: AppColors.subtitleColor(context),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAiDifficultySelector(
    BuildContext context,
    String userName,
    dynamic service,
  ) {
    final router = GoRouter.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardColor(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        title: Text(
          'Select AI Bot Difficulty',
          style: AppTypography.h3.copyWith(color: AppColors.textColor(context)),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BrandButton(
              text: '🌱 Easy Practice Bot',
              type: BrandButtonType.secondary,
              onPressed: () async {
                Navigator.of(context).pop();
                final botSessionId = await service.createBotMatch(
                  userName: userName,
                  difficulty: 'easy',
                );
                router.push(
                  '/arena/battle',
                  extra: DuelBattleArgs(sessionId: botSessionId),
                );
              },
            ),
            const SizedBox(height: AppSpacing.xs),
            BrandButton(
              text: '⚡ Normal Scholar Bot',
              type: BrandButtonType.gold,
              onPressed: () async {
                Navigator.of(context).pop();
                final botSessionId = await service.createBotMatch(
                  userName: userName,
                  difficulty: 'normal',
                );
                router.push(
                  '/arena/battle',
                  extra: DuelBattleArgs(sessionId: botSessionId),
                );
              },
            ),
            const SizedBox(height: AppSpacing.xs),
            BrandButton(
              text: '👑 Hard Master Bot',
              type: BrandButtonType.primary,
              onPressed: () async {
                Navigator.of(context).pop();
                final botSessionId = await service.createBotMatch(
                  userName: userName,
                  difficulty: 'hard',
                );
                router.push(
                  '/arena/battle',
                  extra: DuelBattleArgs(sessionId: botSessionId),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final langCode = ref.watch(localizationProvider);

    return PopScope(
      canPop: !_isSearching,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_isSearching) {
          _cancelMatchmaking();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            RegionalStrings.get(langCode, 'battleArena'),
            style: AppTypography.h2.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColors.forest700,
          elevation: 0,
        ),
        body: LumadBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: AppSpacing.xs),

                  // Hero Arena Banner (Hidden when searching to avoid repetition above radar)
                  if (!_isSearching) ...[
                    BrandCard(
                          backgroundColor: AppColors.gold500,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.flash_on,
                                  color: AppColors.forest900,
                                  size: 48,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'PLAYER VS PLAYER ARENA',
                                  style: AppTypography.h2ExtraBold.copyWith(
                                    color: AppColors.forest900,
                                    fontSize: 18,
                                    letterSpacing: 1.2,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        )
                        .animate()
                        .slideX(begin: -0.4, end: 0)
                        .fadeIn(duration: 500.ms),
                    const SizedBox(height: AppSpacing.lg),
                  ],

                  if (_isSearching) ...[
                    RadarScannerWidget(
                      searchTimeLeft: _searchTimeLeft,
                      onCancel: _cancelMatchmaking,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    BrandButton(
                      text: RegionalStrings.get(langCode, 'cancelSearch'),
                      type: BrandButtonType.secondary,
                      onPressed: _cancelMatchmaking,
                    ),
                  ] else ...[
                    // Public Matchmaking Button
                    BrandButton(
                      text: RegionalStrings.get(
                        langCode,
                        'findOpponentAndEnterBattle',
                      ),
                      type: BrandButtonType.gold,
                      icon: Icons.sports_kabaddi,
                      onPressed: _startMatchmaking,
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Private Friend Room Buttons (Create Code / Join Code)
                    Row(
                      children: [
                        Expanded(
                          child: BrandButton(
                            text: RegionalStrings.get(
                              langCode,
                              'createRoomCode',
                            ),
                            type: BrandButtonType.secondary,
                            icon: Icons.qr_code,
                            onPressed: _showCreateRoomModal,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: BrandButton(
                            text: RegionalStrings.get(langCode, 'joinRoomCode'),
                            type: BrandButtonType.secondary,
                            icon: Icons.meeting_room,
                            onPressed: _showJoinRoomModal,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
