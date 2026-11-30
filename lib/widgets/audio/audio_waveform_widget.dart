import 'dart:math';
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

class _AudioWaveformWidgetState extends State<AudioWaveformWidget> with SingleTickerProviderStateMixin {
  late AnimationController _equalizerController;

  @override
  void initState() {
    super.initState();
    _equalizerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    if (widget.isRecording) {
      _equalizerController.repeat();
    }
  }

  @override
  void didUpdateWidget(AudioWaveformWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRecording && !oldWidget.isRecording) {
      _equalizerController.repeat();
    } else if (!widget.isRecording && oldWidget.isRecording) {
      _equalizerController.stop();
      _equalizerController.reset();
    }
  }

  @override
  void dispose() {
    _equalizerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseHeights = (widget.amplitudes != null && widget.amplitudes!.isNotEmpty)
        ? widget.amplitudes!
        : (widget.isRecording
            ? [18.0, 36.0, 54.0, 72.0, 40.0, 24.0, 60.0, 80.0, 48.0, 30.0, 66.0, 85.0, 50.0, 28.0, 45.0, 75.0, 35.0, 60.0, 82.0, 44.0, 22.0, 50.0, 70.0, 38.0]
            : [10.0, 18.0, 28.0, 20.0, 14.0, 22.0, 32.0, 24.0, 16.0, 26.0, 34.0, 18.0, 12.0, 22.0, 30.0, 16.0, 20.0, 28.0, 14.0, 22.0, 26.0, 18.0, 12.0, 16.0]);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.creamSurface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.creamBorder, width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            offset: Offset(0, 2),
            blurRadius: 4,
          ),
        ],
      ),
      child: AnimatedBuilder(
        animation: _equalizerController,
        builder: (context, child) {
          final progress = _equalizerController.value;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: baseHeights.asMap().entries.map((entry) {
                final index = entry.key;
                final baseH = entry.value;

                // Add phase-shifted sine wave oscillation during active recording
                double targetH = baseH;
                if (widget.isRecording) {
                  final phase = (index * 0.4) + (progress * 2 * pi);
                  final sineFactor = 0.5 + 0.5 * sin(phase);
                  targetH = (baseH * 0.4) + (baseH * 0.6 * sineFactor);
                }

                return TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 8.0, end: targetH),
                  duration: const Duration(milliseconds: 120),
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
          );
        },
      ),
    );
  }
}
