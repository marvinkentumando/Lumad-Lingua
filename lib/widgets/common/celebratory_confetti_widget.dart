import 'dart:math';
import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import '../../utils/constants.dart';

enum ConfettiPreset {
  goldAndForest,
  fireAndGold,
  rainbow,
  emeraldGold,
}

/// A rich, multi-cannon confetti celebration widget with dual side-cannons,
/// high particle density, custom star path drawing, and custom physics.
class CelebratoryConfettiWidget extends StatelessWidget {
  final ConfettiController confettiController;
  final ConfettiPreset preset;
  final bool includeCenterBurst;
  final List<Color>? customColors;

  const CelebratoryConfettiWidget({
    super.key,
    required this.confettiController,
    this.preset = ConfettiPreset.goldAndForest,
    this.includeCenterBurst = true,
    this.customColors,
  });

  List<Color> get _colors {
    if (customColors != null && customColors!.isNotEmpty) {
      return customColors!;
    }
    switch (preset) {
      case ConfettiPreset.fireAndGold:
        return const [
          AppColors.gold500,
          AppColors.terracotta,
          Colors.orange,
          Colors.amber,
          Colors.redAccent,
          Colors.deepOrange,
        ];
      case ConfettiPreset.rainbow:
        return const [
          AppColors.gold500,
          AppColors.forestGreen,
          Colors.amber,
          Colors.purpleAccent,
          Colors.cyanAccent,
          Colors.orange,
          Colors.pinkAccent,
        ];
      case ConfettiPreset.emeraldGold:
        return const [
          AppColors.gold500,
          AppColors.forest500,
          AppColors.semanticGreen,
          Colors.amber,
          Colors.white,
          Colors.tealAccent,
        ];
      case ConfettiPreset.goldAndForest:
        return const [
          AppColors.gold500,
          AppColors.forestGreen,
          Colors.amber,
          Colors.orange,
          Colors.greenAccent,
          Colors.yellowAccent,
        ];
    }
  }

  /// Draws a 5-pointed star particle path for confetti
  static Path drawStar(Size size) {
    double degToRad(double deg) => deg * (pi / 180.0);

    const numberOfPoints = 5;
    final halfWidth = size.width / 2;
    final externalRadius = halfWidth;
    final internalRadius = halfWidth / 2.5;
    final degreesPerStep = degToRad(360 / numberOfPoints);
    final halfDegreesPerStep = degreesPerStep / 2;
    final path = Path();
    final fullAngle = degToRad(360);

    double startAngle = degToRad(-90);
    path.moveTo(
      halfWidth + externalRadius * cos(startAngle),
      halfWidth + externalRadius * sin(startAngle),
    );

    for (double step = 0; step < fullAngle; step += degreesPerStep) {
      path.lineTo(
        halfWidth + externalRadius * cos(startAngle + step),
        halfWidth + externalRadius * sin(startAngle + step),
      );
      path.lineTo(
        halfWidth + internalRadius * cos(startAngle + step + halfDegreesPerStep),
        halfWidth + internalRadius * sin(startAngle + step + halfDegreesPerStep),
      );
    }
    path.close();
    return path;
  }

  @override
  Widget build(BuildContext context) {
    final activeColors = _colors;

    return IgnorePointer(
      child: Stack(
        children: [
          // Left side cannon shooting up and inwards
          Align(
            alignment: Alignment.bottomLeft,
            child: ConfettiWidget(
              confettiController: confettiController,
              blastDirection: -pi / 4, // 45 degrees up-right
              blastDirectionality: BlastDirectionality.directional,
              emissionFrequency: 0.05,
              numberOfParticles: 20,
              maxBlastForce: 35,
              minBlastForce: 15,
              gravity: 0.1,
              shouldLoop: false,
              colors: activeColors,
              createParticlePath: drawStar,
            ),
          ),

          // Right side cannon shooting up and inwards
          Align(
            alignment: Alignment.bottomRight,
            child: ConfettiWidget(
              confettiController: confettiController,
              blastDirection: -3 * pi / 4, // 45 degrees up-left
              blastDirectionality: BlastDirectionality.directional,
              emissionFrequency: 0.05,
              numberOfParticles: 20,
              maxBlastForce: 35,
              minBlastForce: 15,
              gravity: 0.1,
              shouldLoop: false,
              colors: activeColors,
              createParticlePath: drawStar,
            ),
          ),

          // Center explosive burst for dense focal celebration
          if (includeCenterBurst)
            Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: confettiController,
                blastDirectionality: BlastDirectionality.explosive,
                emissionFrequency: 0.05,
                numberOfParticles: 25,
                maxBlastForce: 25,
                minBlastForce: 10,
                gravity: 0.12,
                shouldLoop: false,
                colors: activeColors,
              ),
            ),
        ],
      ),
    );
  }
}
