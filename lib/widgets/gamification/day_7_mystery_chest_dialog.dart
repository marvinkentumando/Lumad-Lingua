import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../utils/constants.dart';
import '../../providers/auth_provider.dart';
import '../common/brand_button.dart';

void showDay7MysteryChestDialog(BuildContext context, WidgetRef ref) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => _MysteryChestDialogContent(ref: ref),
  );
}

class _MysteryChestDialogContent extends ConsumerStatefulWidget {
  final WidgetRef ref;

  const _MysteryChestDialogContent({required this.ref});

  @override
  ConsumerState<_MysteryChestDialogContent> createState() => _MysteryChestDialogContentState();
}

class _MysteryChestDialogContentState extends ConsumerState<_MysteryChestDialogContent> with SingleTickerProviderStateMixin {
  late ConfettiController _confettiController;
  late AnimationController _shakeController;
  bool _isOpened = false;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 4));
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _openChest() {
    if (_isOpened) return;
    setState(() {
      _isOpened = true;
    });
    _shakeController.stop();
    _confettiController.play();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        AlertDialog(
          backgroundColor: AppColors.cardColor(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.modal)),
          title: Column(
            children: [
              // Glowing Rays & Chest Icon
              Stack(
                alignment: Alignment.center,
                children: [
                  // Glowing Rays behind chest when opened
                  if (_isOpened)
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.gold500.withValues(alpha: 0.6),
                            AppColors.gold500.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ).animate().scale(begin: const Offset(0.5, 0.5), end: const Offset(1.4, 1.4), duration: 600.ms, curve: Curves.easeOut),

                  // Chest Container with Gentle Shaking in Closed State / Lid Popping in Open State
                  AnimatedBuilder(
                    animation: _shakeController,
                    builder: (context, child) {
                      final double angle = _isOpened ? 0.0 : (_shakeController.value - 0.5) * 0.12;
                      return Transform.rotate(
                        angle: angle,
                        child: GestureDetector(
                          onTap: _openChest,
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.gold500.withValues(alpha: 0.25),
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.gold500, width: 2.5),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.gold700.withValues(alpha: _isOpened ? 0.8 : 0.4),
                                  blurRadius: _isOpened ? 20 : 12,
                                  spreadRadius: _isOpened ? 6 : 2,
                                ),
                              ],
                            ),
                            child: Text(
                              _isOpened ? '💎' : '🎁',
                              style: TextStyle(fontSize: _isOpened ? 60 : 54),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _isOpened ? 'CHEST UNLOCKED! 🎉' : 'DAY 7 MYSTERY CHEST!',
                style: AppTypography.h1ExtraBold.copyWith(color: AppColors.gold400, fontSize: 22, letterSpacing: 1.2),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isOpened
                    ? 'Exclusive tribal rewards revealed! Claim them to add to your inventory:'
                    : 'Tap the glowing chest above to crack it open and reveal your rewards!',
                style: AppTypography.body.copyWith(color: AppColors.subtitleColor(context)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              AnimatedOpacity(
                opacity: _isOpened ? 1.0 : 0.4,
                duration: const Duration(milliseconds: 400),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.forest800,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.gold500, width: 1.5),
                  ),
                  child: Column(
                    children: [
                      _buildRewardItem(Icons.diamond, '+100 Bonus Crystals 💎', AppColors.gold400),
                      const Divider(color: AppColors.forest700),
                      _buildRewardItem(Icons.ac_unit, '+1 Free Streak Freeze 🧊', AppColors.gold400),
                      const Divider(color: AppColors.forest700),
                      _buildRewardItem(Icons.wallpaper, 'Ancestral Gold Harvest Banner 🎨', AppColors.gold400),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            BrandButton(
              text: _isOpened ? 'Claim All Rewards 🎁' : 'Open Chest 🔓',
              type: BrandButtonType.gold,
              onPressed: !_isOpened
                  ? _openChest
                  : () async {
                      _confettiController.dispose();
                      Navigator.of(context).pop();

                      final authNotifier = widget.ref.read(authStateProvider.notifier);
                      final user = widget.ref.read(authStateProvider).value;
                      if (user != null) {
                        final newInventory = List<String>.from(user.inventory);
                        if (!newInventory.contains('day_7_chest_claimed')) {
                          newInventory.add('day_7_chest_claimed');
                        }
                        if (!newInventory.contains('banner_ancestral_gold')) {
                          newInventory.add('banner_ancestral_gold');
                        }

                        final updated = user.copyWith(
                          crystals: user.crystals + 100,
                          streakFreezes: user.streakFreezes + 1,
                          inventory: newInventory,
                          equippedBanner: user.equippedBanner ?? 'banner_ancestral_gold',
                        );

                        await authNotifier.updateUser(updated);

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Rewards Claimed! +100 Crystals, +1 Streak Freeze & Profile Banner unlocked! 🎁'),
                            ),
                          );
                        }
                      }
                    },
            ),
          ],
        ),
        ConfettiWidget(
          confettiController: _confettiController,
          blastDirectionality: BlastDirectionality.explosive,
          shouldLoop: false,
          colors: const [
            AppColors.gold500,
            AppColors.forestGreen,
            Colors.amber,
            Colors.orange,
            Colors.greenAccent,
          ],
        ),
      ],
    );
  }
}

Widget _buildRewardItem(IconData icon, String text, Color color) {
  return Row(
    children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(width: 8),
      Expanded(
        child: Text(text, style: AppTypography.labelBold.copyWith(color: Colors.white, fontSize: 13)),
      ),
    ],
  );
}

