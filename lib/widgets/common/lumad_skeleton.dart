import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../utils/constants.dart';

class LumadSkeleton extends StatelessWidget {
  final double? width;
  final double? height;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;

  const LumadSkeleton({
    super.key,
    this.width,
    this.height,
    this.borderRadius = 12.0,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
          width: width,
          height: height,
          margin: margin,
          decoration: BoxDecoration(
            color: AppColors.creamBorder.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        )
        .animate(onPlay: (controller) => controller.repeat())
        .shimmer(
          duration: 1200.ms,
          color: AppColors.creamTint.withValues(alpha: 0.8),
        );
  }
}

class LumadCardSkeleton extends StatelessWidget {
  const LumadCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                LumadSkeleton(width: 48, height: 48, borderRadius: 24),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LumadSkeleton(
                        width: double.infinity,
                        height: 16,
                        borderRadius: 4,
                      ),
                      SizedBox(height: 8),
                      LumadSkeleton(width: 120, height: 12, borderRadius: 4),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            LumadSkeleton(width: double.infinity, height: 12, borderRadius: 4),
            SizedBox(height: 8),
            LumadSkeleton(width: 200, height: 12, borderRadius: 4),
          ],
        ),
      ),
    );
  }
}

class LumadListSkeleton extends StatelessWidget {
  final int itemCount;

  const LumadListSkeleton({super.key, this.itemCount = 5});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: itemCount,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemBuilder: (context, index) => const LumadCardSkeleton(),
    );
  }
}

class LumadProfileSkeleton extends StatelessWidget {
  const LumadProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const SizedBox(height: 24),
            const LumadSkeleton(width: 96, height: 96, borderRadius: 48),
            const SizedBox(height: 16),
            const LumadSkeleton(width: 180, height: 20, borderRadius: 6),
            const SizedBox(height: 8),
            const LumadSkeleton(width: 120, height: 14, borderRadius: 4),
            const SizedBox(height: 32),
            Row(
              children: const [
                Expanded(child: LumadSkeleton(height: 80, borderRadius: 16)),
                SizedBox(width: 16),
                Expanded(child: LumadSkeleton(height: 80, borderRadius: 16)),
              ],
            ),
            const SizedBox(height: 24),
            const LumadCardSkeleton(),
            const LumadCardSkeleton(),
          ],
        ),
      ),
    );
  }
}
