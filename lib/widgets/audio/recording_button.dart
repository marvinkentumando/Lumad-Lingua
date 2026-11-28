import 'package:flutter/material.dart';
import '../../utils/constants.dart';

class RecordingButton extends StatefulWidget {
  final bool isRecording;
  final VoidCallback onTap;

  const RecordingButton({
    super.key,
    required this.isRecording,
    required this.onTap,
  });

  @override
  State<RecordingButton> createState() => _RecordingButtonState();
}

class _RecordingButtonState extends State<RecordingButton> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _rippleController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    if (widget.isRecording) {
      _pulseController.repeat(reverse: true);
      _rippleController.repeat();
    }
  }

  @override
  void didUpdateWidget(RecordingButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRecording && !oldWidget.isRecording) {
      _pulseController.repeat(reverse: true);
      _rippleController.repeat();
    } else if (!widget.isRecording && oldWidget.isRecording) {
      _pulseController.stop();
      _pulseController.reset();
      _rippleController.stop();
      _rippleController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rippleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_pulseAnimation, _rippleController]),
        builder: (context, child) {
          final scale = widget.isRecording ? _pulseAnimation.value : 1.0;
          return Stack(
            alignment: Alignment.center,
            children: [
              if (widget.isRecording) ...[
                // Ripple Ring 1
                Transform.scale(
                  scale: 1.0 + (_rippleController.value * 0.6),
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.semanticRed.withValues(alpha: 1.0 - _rippleController.value),
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
                // Ripple Ring 2
                Transform.scale(
                  scale: 1.0 + (((_rippleController.value + 0.5) % 1.0) * 0.6),
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.semanticRed.withValues(alpha: 1.0 - ((_rippleController.value + 0.5) % 1.0)),
                        width: 2.0,
                      ),
                    ),
                  ),
                ),
              ],
              Transform.scale(
                scale: scale,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: widget.isRecording ? 80 : 70,
                  height: widget.isRecording ? 80 : 70,
                  decoration: BoxDecoration(
                    color: widget.isRecording ? AppColors.semanticRed : AppColors.gold500,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.isRecording ? AppColors.semanticRed : AppColors.gold700,
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (widget.isRecording ? AppColors.semanticRed : AppColors.gold500).withValues(alpha: 0.5),
                        blurRadius: widget.isRecording ? 20 : 8,
                        spreadRadius: widget.isRecording ? 6 : 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    widget.isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                    color: widget.isRecording ? Colors.white : AppColors.forest900,
                    size: widget.isRecording ? 36 : 32,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

