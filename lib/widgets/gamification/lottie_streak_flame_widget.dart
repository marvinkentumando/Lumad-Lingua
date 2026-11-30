import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../utils/constants.dart';

class LottieStreakFlameWidget extends StatefulWidget {
  final int streakDays;

  const LottieStreakFlameWidget({super.key, required this.streakDays});

  @override
  State<LottieStreakFlameWidget> createState() => _LottieStreakFlameWidgetState();
}

class _LottieStreakFlameWidgetState extends State<LottieStreakFlameWidget> with SingleTickerProviderStateMixin {
  late AnimationController _flickerController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _flickerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 0.94, end: 1.18).animate(
      CurvedAnimation(
        parent: _flickerController,
        curve: Curves.easeInOutSine,
      ),
    );

    _opacityAnimation = Tween<double>(begin: 0.75, end: 1.0).animate(
      CurvedAnimation(
        parent: _flickerController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _flickerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool hasStreak = widget.streakDays > 0;
    final double scale = widget.streakDays >= 8 ? 1.25 : (widget.streakDays >= 4 ? 1.1 : 0.95);
    final Color primaryAuraColor = widget.streakDays >= 8
        ? AppColors.gold500
        : (widget.streakDays >= 4 ? AppColors.terracotta : AppColors.gold400);

    final Color flameColor = hasStreak
        ? (widget.streakDays >= 8 ? AppColors.gold400 : AppColors.terracotta)
        : Colors.grey;

    return AnimatedBuilder(
      animation: _flickerController,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Outer Glowing Flickering Aura Ring
            Transform.scale(
              scale: _scaleAnimation.value * (widget.streakDays >= 8 ? 1.1 : 1.0),
              child: Container(
                width: 42 * scale,
                height: 42 * scale,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: primaryAuraColor.withValues(alpha: (hasStreak ? 0.35 : 0.08) * _opacityAnimation.value),
                  boxShadow: [
                    if (hasStreak)
                      BoxShadow(
                        color: primaryAuraColor.withValues(alpha: 0.65 * _opacityAnimation.value),
                        blurRadius: (widget.streakDays >= 8 ? 18 : 12) * scale * _scaleAnimation.value,
                        spreadRadius: (widget.streakDays >= 8 ? 4 : 2) * scale,
                      ),
                  ],
                ),
              ),
            ),

            // Secondary inner pulsing ring for high streaks (4+ days)
            if (widget.streakDays >= 4)
              Transform.scale(
                scale: (2.0 - _scaleAnimation.value) * 0.9,
                child: Container(
                  width: 32 * scale,
                  height: 32 * scale,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.gold400.withValues(alpha: 0.5 * _opacityAnimation.value),
                      width: 1.5,
                    ),
                  ),
                ),
              ),

            // Dynamic Flame Icon with Shimmer & Scale Bounce
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Icon(
                    Icons.local_fire_department,
                    color: flameColor,
                    size: 28 * scale,
                  ),
                ).animate(onPlay: (c) => c.repeat(reverse: true))
                 .shimmer(duration: (widget.streakDays >= 8 ? 800.ms : 1300.ms), color: AppColors.gold300),
                const SizedBox(width: 3),
                Text(
                  '${widget.streakDays}',
                  style: AppTypography.mono.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14 * scale,
                    shadows: [
                      if (hasStreak)
                        Shadow(
                          color: primaryAuraColor.withValues(alpha: 0.8),
                          blurRadius: 6,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

