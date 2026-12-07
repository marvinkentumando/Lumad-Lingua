import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../utils/constants.dart';
import '../../providers/theme_provider.dart';
import 'offline_banner_widget.dart';

class LumadBackground extends ConsumerWidget {
  final Widget child;
  final bool showOfflineBanner;

  const LumadBackground({
    super.key,
    required this.child,
    this.showOfflineBanner = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCustomActive = ref.watch(customThemeAccentProvider);
    final culturalSkin = ref.watch(culturalThemeProvider);

    List<Color> gradientColors;
    CustomPainter? painter;

    switch (culturalSkin) {
      case CulturalThemeSkin.abacaWeave:
        gradientColors = isDark
            ? [const Color(0xFF380A12), const Color(0xFF1A0607)]
            : [const Color(0xFFFBE9E7), const Color(0xFFD7CCC8)];
        painter = MansakaPatternPainter(isDark: isDark);
        break;
      case CulturalThemeSkin.indigoGeometric:
        gradientColors = isDark
            ? [const Color(0xFF070F17), const Color(0xFF000F14)]
            : [const Color(0xFFE8F4F8), const Color(0xFFC5E1A5)];
        painter = TribalChevronPainter(isDark: isDark);
        break;
      case CulturalThemeSkin.royalCrimson:
        gradientColors = isDark
            ? [const Color(0xFF380A12), const Color(0xFF0D0103)]
            : [const Color(0xFFFFD1DC), const Color(0xFFE8929E)];
        painter = null;
        break;
      case CulturalThemeSkin.solidForest:
        gradientColors = isDark
            ? [const Color(0xFF0E3316), const Color(0xFF061A0A)]
            : [const Color(0xFFFEF8ED), const Color(0xFFE2D4B5)];
        painter = null;
        break;
      case CulturalThemeSkin.ancestralForest:
        if (isCustomActive) {
          gradientColors = isDark
              ? [const Color(0xFF1F0508), const Color(0xFF080102)]
              : [const Color(0xFFFFF0F3), const Color(0xFFF7D9DE)];
        } else {
          gradientColors = isDark
              ? [
                  const Color(0xFF0E3316),
                  const Color(0xFF143D1E),
                  const Color(0xFF061A0A),
                ]
              : [const Color(0xFFFEF8ED), const Color(0xFFF1E2C8)];
        }
        painter = MansakaPatternPainter(isDark: isDark);
        break;
    }

    final innerChild = Column(
      children: [
        if (showOfflineBanner) const OfflineBannerWidget(),
        Expanded(child: child),
      ],
    );

    return SizedBox.expand(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: painter != null
            ? CustomPaint(painter: painter, child: innerChild)
            : innerChild,
      ),
    );
  }
}

class MansakaPatternPainter extends CustomPainter {
  final bool isDark;

  MansakaPatternPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? AppColors.gold500 : AppColors.forest700).withValues(
        alpha: isDark ? 0.05 : 0.04,
      )
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const double spacing = 40.0;

    for (double i = -size.height; i < size.width + size.height; i += spacing) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
      canvas.drawLine(
        Offset(i, size.height),
        Offset(i + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class TribalChevronPainter extends CustomPainter {
  final bool isDark;

  TribalChevronPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? AppColors.gold400 : AppColors.forest800).withValues(
        alpha: isDark ? 0.06 : 0.05,
      )
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const double step = 30.0;
    for (double y = 0; y < size.height + step; y += step) {
      final path = Path();
      path.moveTo(0, y);
      for (double x = 0; x < size.width; x += step) {
        path.relativeLineTo(step / 2, step / 2);
        path.relativeLineTo(step / 2, -step / 2);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
