import 'package:flutter/material.dart';

import '../../utils/constants.dart';

class PitchContourWidget extends StatefulWidget {
  final List<double>? learnerPitchPoints;
  final List<double>? referencePitchPoints;
  final double? score;
  final String? phraseTitle;
  final int? earnedXp;
  final int? earnedCrystals;

  const PitchContourWidget({
    super.key,
    this.learnerPitchPoints,
    this.referencePitchPoints,
    this.score,
    this.phraseTitle,
    this.earnedXp,
    this.earnedCrystals,
  });

  @override
  State<PitchContourWidget> createState() => _PitchContourWidgetState();
}

class _PitchContourWidgetState extends State<PitchContourWidget> {
  bool _showAdvancedGraph = false;

  @override
  Widget build(BuildContext context) {
    final defaultRef = const [
      30.0,
      45.0,
      60.0,
      75.0,
      65.0,
      50.0,
      40.0,
      55.0,
      70.0,
      80.0,
      60.0,
      35.0,
    ];
    final defaultLearner = const [
      28.0,
      42.0,
      58.0,
      72.0,
      62.0,
      48.0,
      42.0,
      52.0,
      68.0,
      78.0,
      58.0,
      32.0,
    ];

    final refPoints =
        (widget.referencePitchPoints != null &&
            widget.referencePitchPoints!.isNotEmpty)
        ? widget.referencePitchPoints!
        : defaultRef;
    final learnerPoints =
        (widget.learnerPitchPoints != null &&
            widget.learnerPitchPoints!.isNotEmpty)
        ? widget.learnerPitchPoints!
        : defaultLearner;

    final actualScore = widget.score;
    int starCount = 0;
    String message =
        'Tap the microphone below and record your speech to evaluate your pronunciation.';

    if (actualScore != null) {
      if (actualScore >= 80.0) {
        starCount = 5;
        message = 'Outstanding! Native-level pronunciation!';
      } else if (actualScore >= 60.0) {
        starCount = 4;
        message = 'Great job! Very close to native pronunciation!';
      } else if (actualScore >= 40.0) {
        starCount = 3;
        message = 'Good effort! Keep practicing to refine your tone.';
      } else if (actualScore >= 20.0) {
        starCount = 2;
        message = 'Keep trying! Listen to the native speaker again.';
      } else {
        starCount = 1;
        message = 'Needs work. Try speaking louder and clearer.';
      }
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1B5A2C),
            Color(0xFF144722),
            Color(0xFF0F3A1A),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.forest700,
          width: 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF0A140B),
            offset: Offset(0, 4),
            blurRadius: 0,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header Row: Centered Vector Star Cluster / Ready State
          Center(
            child: actualScore == null
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        color: AppColors.gold500,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Ready',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.gold400,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(5, (index) {
                      final isEarned = index < starCount;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2.0),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0.0, end: 1.0),
                          duration: Duration(milliseconds: 300 + (index * 100)),
                          curve: Curves.elasticOut,
                          builder: (context, scale, child) {
                            return Transform.scale(
                              scale: isEarned ? scale : 1.0,
                              child: Icon(
                                isEarned
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                color: isEarned
                                    ? AppColors.gold400
                                    : Colors.white24,
                                size: 26,
                              ),
                            );
                          },
                        ),
                      );
                    }),
                  ),
          ),
          const SizedBox(height: 8),

          // Encouraging friendly message
          Text(
            message,
            style: AppTypography.body.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          if (actualScore != null) ...[
            const SizedBox(height: 12),
            // Category Rating Indicators (Tune, Speed, Clarity)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildCategoryBadge(
                  context,
                  iconData: Icons.music_note_rounded,
                  label: 'Tune',
                  starsEarned: actualScore >= 80 ? 3 : (actualScore >= 50 ? 2 : 1),
                ),
                _buildCategoryBadge(
                  context,
                  iconData: Icons.timer_rounded,
                  label: 'Speed',
                  starsEarned: actualScore >= 70 ? 3 : (actualScore >= 40 ? 2 : 1),
                ),
                _buildCategoryBadge(
                  context,
                  iconData: Icons.record_voice_over_rounded,
                  label: 'Clarity',
                  starsEarned: actualScore >= 75 ? 3 : (actualScore >= 45 ? 2 : 1),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),

          // Wave Graph Toggle Button
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                setState(() {
                  _showAdvancedGraph = !_showAdvancedGraph;
                });
              },
              icon: Icon(
                _showAdvancedGraph
                    ? Icons.visibility_off
                    : Icons.show_chart_rounded,
                size: 14,
                color: AppColors.gold400,
              ),
              label: Text(
                _showAdvancedGraph ? 'Hide Contour' : 'View Contour',
                style: const TextStyle(
                  color: AppColors.gold400,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(50, 24),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),

          if (_showAdvancedGraph) ...[
            const SizedBox(height: 4),
            SizedBox(
              height: 90,
              width: double.infinity,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (context, animValue, child) {
                  return CustomPaint(
                    painter: _PitchContourPainter(
                      refPoints: refPoints,
                      learnerPoints: learnerPoints,
                      score: widget.score ?? 85.0,
                      animProgress: animValue,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Row(
                  children: [
                    Container(width: 10, height: 2, color: AppColors.gold500),
                    const SizedBox(width: 4),
                    Text(
                      'Elder',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.gold400,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 2,
                      color: (widget.score ?? 0.0) >= 75.0
                          ? AppColors.semanticGreen
                          : AppColors.terracotta,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'You',
                      style: AppTypography.caption.copyWith(
                        color: Colors.white70,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
          if (widget.earnedXp != null && widget.earnedCrystals != null) ...[
            const SizedBox(height: 12),
            Divider(color: AppColors.gold500.withValues(alpha: 0.3), height: 1),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.bolt, color: AppColors.gold500, size: 22),
                const SizedBox(width: 4),
                Text(
                  '+${widget.earnedXp} XP',
                  style: AppTypography.labelBold.copyWith(
                    color: Colors.white,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(width: 24),
                const Icon(Icons.diamond, color: AppColors.gold500, size: 22),
                const SizedBox(width: 4),
                Text(
                  '+${widget.earnedCrystals} Crystals',
                  style: AppTypography.labelBold.copyWith(
                    color: Colors.white,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCategoryBadge(
    BuildContext context, {
    required IconData iconData,
    required String label,
    required int starsEarned,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.forest800,
        borderRadius: BorderRadius.circular(AppRadius.button),
        border: Border.all(
          color: AppColors.gold500.withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconData, color: AppColors.gold400, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
          const SizedBox(width: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (index) {
              final active = index < starsEarned;
              return Icon(
                active ? Icons.star_rounded : Icons.star_border_rounded,
                color: active ? AppColors.gold400 : Colors.white24,
                size: 13,
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _PitchContourPainter extends CustomPainter {
  final List<double> refPoints;
  final List<double> learnerPoints;
  final double score;
  final double animProgress;

  _PitchContourPainter({
    required this.refPoints,
    required this.learnerPoints,
    required this.score,
    this.animProgress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double leftPadding = 24.0;
    final double drawWidth = size.width - leftPadding;

    // Clip width dynamically according to animProgress
    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(
        0,
        0,
        leftPadding + (drawWidth * animProgress),
        size.height,
      ),
    );

    // 1. Draw Pitch Frequency Guidelines (High, Mid, Low)
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1.0;

    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    final labels = ['High', 'Mid', 'Low'];
    for (int i = 0; i < 3; i++) {
      final y = 15.0 + (size.height - 30.0) / 2 * i;
      canvas.drawLine(Offset(leftPadding, y), Offset(size.width, y), gridPaint);

      textPainter.text = TextSpan(
        text: labels[i],
        style: const TextStyle(color: Colors.white38, fontSize: 8),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(0, y - 5));
    }

    // 2. Build Paths for Elder Native Reference Curve (Gold)
    final refPath = Path();
    final refFillPath = Path();
    final double stepX = drawWidth / (refPoints.length - 1);

    refFillPath.moveTo(leftPadding, size.height);

    for (int i = 0; i < refPoints.length; i++) {
      final x = leftPadding + (i * stepX);
      final y =
          size.height -
          10.0 -
          (refPoints[i] / 100.0 * (size.height - 20.0)).clamp(
            5.0,
            size.height - 15.0,
          );

      if (i == 0) {
        refPath.moveTo(x, y);
        refFillPath.lineTo(x, y);
      } else {
        refPath.lineTo(x, y);
        refFillPath.lineTo(x, y);
      }
    }
    refFillPath.lineTo(leftPadding + drawWidth, size.height);
    refFillPath.close();

    // Fill area under reference curve
    final refFillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          AppColors.gold500.withValues(alpha: 0.18),
          AppColors.gold500.withValues(alpha: 0.0),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(leftPadding, 0, drawWidth, size.height));
    canvas.drawPath(refFillPath, refFillPaint);

    // Reference Stroke Line
    final refPaint = Paint()
      ..color = AppColors.gold500
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(refPath, refPaint);

    // 3. Build Paths for Learner Voice Contour Curve
    final learnerPath = Path();
    final learnerFillPath = Path();
    final double learnerStepX = drawWidth / (learnerPoints.length - 1);

    learnerFillPath.moveTo(leftPadding, size.height);

    final Color learnerColor = score >= 75.0
        ? AppColors.semanticGreen
        : AppColors.terracotta;

    for (int i = 0; i < learnerPoints.length; i++) {
      final x = leftPadding + (i * learnerStepX);
      final y =
          size.height -
          10.0 -
          (learnerPoints[i] / 100.0 * (size.height - 20.0)).clamp(
            5.0,
            size.height - 15.0,
          );

      if (i == 0) {
        learnerPath.moveTo(x, y);
        learnerFillPath.lineTo(x, y);
      } else {
        learnerPath.lineTo(x, y);
        learnerFillPath.lineTo(x, y);
      }
    }
    learnerFillPath.lineTo(leftPadding + drawWidth, size.height);
    learnerFillPath.close();

    // Fill area under learner curve
    final learnerFillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          learnerColor.withValues(alpha: 0.22),
          learnerColor.withValues(alpha: 0.0),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(leftPadding, 0, drawWidth, size.height));
    canvas.drawPath(learnerFillPath, learnerFillPaint);

    // Learner Stroke Line
    final learnerPaint = Paint()
      ..color = learnerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(learnerPath, learnerPaint);

    // 4. Draw Syllable Alignment Dots
    final int evalCount = refPoints.length < learnerPoints.length
        ? refPoints.length
        : learnerPoints.length;
    for (int i = 0; i < evalCount; i++) {
      final x = leftPadding + (i * stepX);
      final refY =
          size.height -
          10.0 -
          (refPoints[i] / 100.0 * (size.height - 20.0)).clamp(
            5.0,
            size.height - 15.0,
          );
      final learnerY =
          size.height -
          10.0 -
          (learnerPoints[i] / 100.0 * (size.height - 20.0)).clamp(
            5.0,
            size.height - 15.0,
          );

      final double diffPercent = (refPoints[i] - learnerPoints[i]).abs();
      final bool isMatched = diffPercent <= 14.0;

      final dotPaint = Paint()
        ..color = isMatched ? AppColors.semanticGreen : AppColors.terracotta
        ..style = PaintingStyle.fill;

      canvas.drawCircle(Offset(x, learnerY), isMatched ? 3.5 : 4.0, dotPaint);

      if (!isMatched) {
        final warningLinePaint = Paint()
          ..color = AppColors.terracotta.withValues(alpha: 0.5)
          ..strokeWidth = 1.0;
        canvas.drawLine(Offset(x, refY), Offset(x, learnerY), warningLinePaint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PitchContourPainter oldDelegate) {
    return oldDelegate.score != score ||
        oldDelegate.animProgress != animProgress ||
        oldDelegate.refPoints != refPoints ||
        oldDelegate.learnerPoints != learnerPoints;
  }
}
