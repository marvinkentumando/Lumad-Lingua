import 'package:flutter/material.dart';

import '../../utils/constants.dart';

class AudioWaveformWidget extends StatefulWidget {
  final bool isRecording;
  final List<double>? amplitudes;

  const AudioWaveformWidget({
    super.key,
    required this.isRecording,
    this.amplitudes,
  });

  @override
  State<AudioWaveformWidget> createState() => _AudioWaveformWidgetState();
}

class _AudioWaveformWidgetState extends State<AudioWaveformWidget> {
  @override
  Widget build(BuildContext context) {
    final baseHeights =
        (widget.amplitudes != null && widget.amplitudes!.isNotEmpty)
        ? widget.amplitudes!
        : (widget.isRecording
              ? List.filled(24, 15.0)
              : [
                  10.0,
                  18.0,
                  28.0,
                  20.0,
                  14.0,
                  22.0,
                  32.0,
                  24.0,
                  16.0,
                  26.0,
                  34.0,
                  18.0,
                  12.0,
                  22.0,
                  30.0,
                  16.0,
                  20.0,
                  28.0,
                  14.0,
                  22.0,
                  26.0,
                  18.0,
                  12.0,
                  16.0,
                ]);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: AppColors.creamSurface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.creamBorder, width: 1.0),
        boxShadow: const [
          BoxShadow(color: Colors.black12, offset: Offset(0, 2), blurRadius: 4),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: baseHeights.asMap().entries.map((entry) {
            final baseH = entry.value;
            final targetH = baseH.clamp(8.0, 90.0);

            return TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 8.0, end: targetH),
              duration: const Duration(milliseconds: 100),
              curve: Curves.easeOutCubic,
              builder: (context, val, child) {
                return Container(
                  width: 3.5,
                  height: val,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: widget.isRecording
                          ? [AppColors.semanticRed, AppColors.terracotta]
                          : [AppColors.gold500, AppColors.gold700],
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                    ),
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: [
                      if (widget.isRecording && val > 40)
                        BoxShadow(
                          color: AppColors.semanticRed.withValues(alpha: 0.5),
                          blurRadius: 4,
                          spreadRadius: 0.5,
                        ),
                    ],
                  ),
                );
              },
            );
          }).toList(),
        ),
      ),
    );
  }
}
