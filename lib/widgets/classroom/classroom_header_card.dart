import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../utils/constants.dart';
import '../../utils/app_localizations.dart';
import '../../providers/localization_provider.dart';

class ClassroomHeaderCard extends ConsumerWidget {
  final String className;
  final String school;
  final String? schoolYear;
  final String joinCode;

  const ClassroomHeaderCard({
    super.key,
    required this.className,
    required this.school,
    this.schoolYear,
    required this.joinCode,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.forest700,
            AppColors.forest500,
            AppColors.forest900,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: const [
          BoxShadow(
            color: AppColors.forest900,
            offset: Offset(0, 6),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  className,
                  style: AppTypography.h2.copyWith(
                    color: Colors.white,
                    fontSize: 22,
                  ),
                ),
              ),
              ClassCodeCopyPill(joinCode: joinCode),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.school, size: 16, color: AppColors.gold500),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  school,
                  style: AppTypography.body.copyWith(
                    color: AppColors.creamBorder,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (schoolYear != null && schoolYear!.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.gold500.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                    border: Border.all(color: AppColors.gold500, width: 1.0),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 12,
                        color: AppColors.gold400,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        schoolYear!,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.gold400,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// 3D Tactile Copy Join Code Pill Button with Spring Feedback & Checkmark State
class ClassCodeCopyPill extends ConsumerStatefulWidget {
  final String joinCode;

  const ClassCodeCopyPill({super.key, required this.joinCode});

  @override
  ConsumerState<ClassCodeCopyPill> createState() => _ClassCodeCopyPillState();
}

class _ClassCodeCopyPillState extends ConsumerState<ClassCodeCopyPill> {
  bool _copied = false;
  bool _pressed = false;

  void _handleCopy() {
    if (widget.joinCode.isEmpty || widget.joinCode == 'CODE') return;
    final langCode = ref.read(localizationProvider);
    Clipboard.setData(ClipboardData(text: widget.joinCode));
    HapticFeedback.lightImpact();
    setState(() {
      _copied = true;
      _pressed = true;
    });

    final copiedMsg = RegionalStrings.get(langCode, 'copiedClassCode');
    final codeMsg = widget.joinCode;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$copiedMsg ($codeMsg) 📋')));

    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _pressed = false);
    });

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final langCode = ref.watch(localizationProvider);
    final codeLabelText = RegionalStrings.get(langCode, 'codeLabel');
    final copiedText = RegionalStrings.get(langCode, 'copied');

    return Semantics(
      button: true,
      label: 'Copy classroom join code ${widget.joinCode}',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: _handleCopy,
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: _copied ? AppColors.semanticGreen : AppColors.gold500,
              borderRadius: BorderRadius.circular(AppRadius.chip),
              border: Border.all(
                color: _copied ? AppColors.semanticGreen : AppColors.gold700,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: _copied
                      ? AppColors.semanticGreen.withValues(alpha: 0.6)
                      : AppColors.gold700,
                  offset: const Offset(0, 3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Row(
                key: ValueKey(_copied),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _copied ? copiedText : '$codeLabelText ${widget.joinCode}',
                    style: AppTypography.labelBold.copyWith(
                      color: _copied ? Colors.white : AppColors.forest900,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _copied ? Icons.check_circle_rounded : Icons.copy_rounded,
                    size: 14,
                    color: _copied ? Colors.white : AppColors.forest900,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
