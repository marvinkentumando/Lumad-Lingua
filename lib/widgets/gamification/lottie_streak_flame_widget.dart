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
    final double scale = widget.streakDays >= 8 ? 1.25 : (widget.streakDays >= 4 ? 1.1 : 0.95);
    final Color auraColor = widget.streakDays >= 8
        ? AppColors.gold500
        : (widget.streakDays >= 4 ? AppColors.terracotta : AppColors.gold400);

    return AnimatedBuilder(
      animation: _flickerController,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Glowing Flickering Aura Ring
            Transform.scale(
              scale: _scaleAnimation.value,
              child: Container(
                width: 40 * scale,
                height: 40 * scale,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: auraColor.withValues(alpha: (widget.streakDays > 0 ? 0.35 : 0.1) * _opacityAnimation.value),
                  boxShadow: [
                    if (widget.streakDays > 0)
                      BoxShadow(
                        color: auraColor.withValues(alpha: 0.6 * _opacityAnimation.value),
                        blurRadius: 14 * scale * _scaleAnimation.value,
                        spreadRadius: 3 * scale,
                      ),
                  ],
                ),
              ),
            ),

            // Dynamic Flame Icon with Shimmer & Flicker
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Icon(
                    Icons.local_fire_department,
                    color: widget.streakDays > 0 ? AppColors.terracotta : Colors.grey,
                    size: 28 * scale,
                  ),
                ).animate(onPlay: (c) => c.repeat(reverse: true))
                 .shimmer(duration: 1200.ms, color: AppColors.gold500),
                const SizedBox(width: 2),
                Text(
                  '${widget.streakDays}',
                  style: AppTypography.mono.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14 * scale,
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

