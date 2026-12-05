import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../config/theme/app_radius.dart';

class DuelTugOfWarBar extends StatelessWidget {
  final String player1Name;
  final int player1Score;
  final int player1Hp;

  final String player2Name;
  final int player2Score;
  final int player2Hp;

  const DuelTugOfWarBar({
    super.key,
    required this.player1Name,
    required this.player1Score,
    required this.player1Hp,
    required this.player2Name,
    required this.player2Score,
    required this.player2Hp,
  });

  @override
  Widget build(BuildContext context) {
    // Calculate tug-of-war ratio based on HP and Score
    // Total max HP is 200 (100 each). Total combined score ratio helps push momentum.
    final totalHp = (player1Hp + player2Hp).clamp(1, 200);
    double p1Ratio = player1Hp / totalHp;

    // Adjust ratio slightly with relative score momentum
    final totalScore = player1Score + player2Score;
    if (totalScore > 0) {
      final scoreBonus = ((player1Score - player2Score) / totalScore) * 0.15;
      p1Ratio = (p1Ratio + scoreBonus).clamp(0.05, 0.95);
    } else {
      p1Ratio = p1Ratio.clamp(0.05, 0.95);
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardColor(context).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.gold500.withValues(alpha: 0.5),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Names & Scores Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Player 1 Info
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.semanticGreen,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        player1Name,
                        style: AppTypography.labelBold.copyWith(
                          fontSize: 13,
                          color: AppColors.textColor(context),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '$player1Score pts',
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.semanticGreen,
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  '⚔️ TUG OF WAR ⚔️',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                    color: AppColors.gold500,
                  ),
                ),
              ),
              // Player 2 Info
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '$player2Score pts',
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.coralRed,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        player2Name,
                        style: AppTypography.labelBold.copyWith(
                          fontSize: 13,
                          color: AppColors.textColor(context),
                        ),
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.coralRed,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Tug-of-War Fluid Animated Gauge Track
          LayoutBuilder(
            builder: (context, constraints) {
              final trackWidth = constraints.maxWidth;
              final markerPosition = (trackWidth * p1Ratio).clamp(
                16.0,
                trackWidth - 16.0,
              );

              return SizedBox(
                height: 24,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    // Outer Gauge Bar Background & Dual Fill
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Row(
                        children: [
                          // Player 1 Side (Green/Gold Gradient)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeOutCubic,
                            width: trackWidth * p1Ratio,
                            height: 14,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.forest800,
                                  AppColors.semanticGreen,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.semanticGreen.withValues(
                                    alpha: 0.6,
                                  ),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                          // Player 2 Side (Coral/Red Gradient)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeOutCubic,
                            width: trackWidth * (1.0 - p1Ratio),
                            height: 14,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.coralRed,
                                  AppColors.forest900,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.coralRed.withValues(
                                    alpha: 0.6,
                                  ),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Dynamic Sliding Tug Marker Icon (⚔️ / Fire Gem)
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.elasticOut,
                      left: markerPosition - 16,
                      child:
                          Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.gold500,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.gold500.withValues(
                                        alpha: 0.8,
                                      ),
                                      blurRadius: 10,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.sports_kabaddi,
                                    color: AppColors.forest900,
                                    size: 18,
                                  ),
                                ),
                              )
                              .animate(onPlay: (c) => c.repeat(reverse: true))
                              .scale(
                                begin: const Offset(0.95, 0.95),
                                end: const Offset(1.08, 1.08),
                                duration: 800.ms,
                              ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 6),

          // HP indicators below bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'HP: $player1Hp/100',
                style: AppTypography.caption.copyWith(
                  color: AppColors.semanticGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'HP: $player2Hp/100',
                style: AppTypography.caption.copyWith(
                  color: AppColors.coralRed,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
