import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../utils/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/duel_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../models/duel_model.dart';
import '../../models/route_args.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/lumad_detail_navbar.dart';
import '../../widgets/common/guest_lock_dialog.dart';
import '../../widgets/arena/radar_scanner_widget.dart';
import '../../widgets/gamification/xp_badge.dart';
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

  void _showOfflineModal() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.forest800,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        title: Row(
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              color: AppColors.gold500,
              size: 28,
            ),
            const SizedBox(width: 8),
            Text(
              'Offline Mode',
              style: AppTypography.h3.copyWith(color: Colors.white),
            ),
          ],
        ),
        content: Text(
          'Live PvP matchmaking and custom rooms require an active internet connection.\n\nWould you like to play against the AI Bot offline instead?',
          style: AppTypography.body.copyWith(color: AppColors.creamBorder),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          BrandButton(
            text: 'Play vs AI Bot',
            type: BrandButtonType.gold,
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _launchBotMatch();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _startMatchmaking() async {
    final isOffline = ref.read(isOfflineProvider);
    if (isOffline) {
      _showOfflineModal();
      return;
    }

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
          setState(() {
            _searchTimeLeft--;
          });
        } else {
          setState(() {
            _searchTimeLeft = 0;
          });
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
    final isOffline = ref.read(isOfflineProvider);
    if (isOffline) {
      _showOfflineModal();
      return;
    }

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
                    style: AppTypography.h3.copyWith(
                      color: AppColors.textColor(modalContext),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: AppColors.subtitleColor(modalContext),
                    ),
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
                  color: AppColors.subtitleColor(modalContext),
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
                      color: AppColors.subtitleColor(modalContext),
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
    final isOffline = ref.read(isOfflineProvider);
    if (isOffline) {
      _showOfflineModal();
      return;
    }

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
                style: AppTypography.h3.copyWith(
                  color: AppColors.textColor(modalContext),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                RegionalStrings.get(langCode, 'enterRoomCodeInstruction'),
                style: AppTypography.body.copyWith(
                  color: AppColors.subtitleColor(modalContext),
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
                  _launchBotMatch();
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

  Future<void> _launchBotMatch() async {
    final user = ref.read(authStateProvider).value;
    final userName = user?.name ?? 'Learner';
    final service = ref.read(duelServiceProvider);
    final router = GoRouter.of(context);

    final botSessionId = await service.createBotMatch(
      userName: userName,
    );
    if (mounted) {
      router.push(
        '/arena/battle',
        extra: DuelBattleArgs(sessionId: botSessionId),
      );
    }
  }

  void _showArenaRulesModal(BuildContext context, String langCode) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardColor(ctx),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        title: Row(
          children: [
            const Icon(Icons.sports_kabaddi, color: AppColors.gold500, size: 28),
            const SizedBox(width: 8),
            Text(
              'Arena Battle Rules',
              style: AppTypography.h3.copyWith(color: AppColors.textColor(ctx)),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '⚔️ Real-Time Tug-of-War PvP Duels\n'
              '• Both players start with 100 HP.\n'
              '• Correct answers deal damage to your rival.\n'
              '• Answering under 2 seconds awards Speed Streak Bonus damage.\n'
              '• First player to deplete opponent\'s HP wins!\n\n'
              '🔑 Friend Private Rooms\n'
              '• Host a room and share the 6-character room code with a classmate to battle directly.',
              style: AppTypography.body.copyWith(
                color: AppColors.textColor(ctx),
                height: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          BrandButton(
            text: 'Got It!',
            type: BrandButtonType.gold,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  ImageProvider? _getAvatarImage(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('http://') ||
        url.startsWith('https://') ||
        url.startsWith('blob:')) {
      return NetworkImage(url);
    }
    if (url.startsWith('assets/')) return AssetImage(url);
    if (!kIsWeb) {
      try {
        final file = File(url);
        if (file.existsSync()) {
          return FileImage(file);
        }
      } catch (_) {}
    }
    return null;
  }

  Widget _buildPlayerStatsCard(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    if (user == null) return const SizedBox.shrink();

    final xp = user.totalXp;
    final hasFrame = user.equippedFrame != null && user.equippedFrame!.isNotEmpty;

    return BrandCard(
      child: Row(
        children: [
          Container(
            padding: hasFrame ? const EdgeInsets.all(2.5) : EdgeInsets.zero,
            decoration: hasFrame
                ? BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.getFrameGradient(user.equippedFrame),
                    border: AppColors.getFrameGradient(user.equippedFrame) == null
                        ? Border.all(color: AppColors.gold500, width: 2.0)
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.getFrameShadowColor(user.equippedFrame)
                            .withValues(alpha: 0.6),
                        blurRadius: 4,
                        spreadRadius: 0.5,
                      ),
                    ],
                  )
                : null,
            child: CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.gold500,
              backgroundImage: _getAvatarImage(user.avatarUrl),
              child: (user.avatarUrl == null || user.avatarUrl!.isEmpty)
                  ? Text(
                      user.name.isNotEmpty
                          ? user.name.substring(0, 1).toUpperCase()
                          : 'L',
                      style: AppTypography.labelBold.copyWith(
                        color: AppColors.forest900,
                        fontSize: 16,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              user.name,
              style: AppTypography.h3.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          XPBadge(xp: xp),
        ],
      ),
    );
  }

  Widget _buildRankedPvPCard(BuildContext context, String langCode) {
    return BrandCard(
      backgroundColor: AppColors.gold500,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.flash_on,
                color: AppColors.forest900,
                size: 26,
              ),
              const SizedBox(width: 8),
              Text(
                RegionalStrings.get(langCode, 'battleArena').toUpperCase(),
                style: AppTypography.h3.copyWith(
                  color: AppColors.forest900,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            RegionalStrings.get(langCode, 'arenaCardSubtitle'),
            style: AppTypography.body.copyWith(
              color: AppColors.forest900,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          BrandButton(
            text: RegionalStrings.get(langCode, 'findOpponent'),
            type: BrandButtonType.primary,
            icon: Icons.sports_kabaddi,
            onPressed: _startMatchmaking,
          ),
        ],
      ),
    );
  }

  Widget _buildFriendRoomCard(BuildContext context, String langCode) {
    return BrandCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.people_alt_outlined,
                color: AppColors.gold500,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                RegionalStrings.get(langCode, 'privateFriendRoomCode').toUpperCase(),
                style: AppTypography.h3.copyWith(
                  color: AppColors.gold400,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            RegionalStrings.get(langCode, 'shareJoinCodeDesc'),
            style: AppTypography.caption.copyWith(
              color: AppColors.creamBorder,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: BrandButton(
                  text: RegionalStrings.get(langCode, 'createRoomCode'),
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
      ),
    );
  }

  Widget _buildAiPracticeCard(BuildContext context) {
    final langCode = ref.read(localizationProvider);
    return BrandCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.smart_toy_outlined,
                color: AppColors.gold500,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                RegionalStrings.get(langCode, 'playAgainstAiRival').toUpperCase(),
                style: AppTypography.h3.copyWith(
                  color: AppColors.gold400,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            RegionalStrings.get(langCode, 'playAiRivalPrompt'),
            style: AppTypography.caption.copyWith(
              color: AppColors.creamBorder,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          BrandButton(
            text: RegionalStrings.get(langCode, 'playAgainstAiRival'),
            icon: Icons.smart_toy,
            type: BrandButtonType.gold,
            onPressed: () => _launchBotMatch(),
          ),
        ],
      ),
    );
  }

  Widget _buildDedicatedSearchScreen(BuildContext context, String langCode) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RadarScannerWidget(
              searchTimeLeft: _searchTimeLeft,
              onCancel: _cancelMatchmaking,
            ),
            const SizedBox(height: AppSpacing.xl),
            BrandButton(
              text: RegionalStrings.get(langCode, 'cancelSearch'),
              type: BrandButtonType.secondary,
              onPressed: _cancelMatchmaking,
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
        appBar: LumadDetailNavbar(
          title: _isSearching
              ? 'Searching for Match...'
              : RegionalStrings.get(langCode, 'battleArena'),
          actions: [
            if (!_isSearching)
              IconButton(
                icon: const Icon(Icons.help_outline, color: Colors.white),
                tooltip: 'Arena Rules & Guide',
                onPressed: () => _showArenaRulesModal(context, langCode),
              ),
          ],
        ),
        body: LumadBackground(
          child: SafeArea(
            child: _isSearching
                ? _buildDedicatedSearchScreen(context, langCode)
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _buildPlayerStatsCard(context),
                        const SizedBox(height: AppSpacing.md),
                        _buildRankedPvPCard(context, langCode),
                        const SizedBox(height: AppSpacing.md),
                        _buildFriendRoomCard(context, langCode),
                        const SizedBox(height: AppSpacing.md),
                        _buildAiPracticeCard(context),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
