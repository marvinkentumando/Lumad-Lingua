import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../utils/constants.dart';
import '../../providers/theme_provider.dart';

class LumadDetailNavbar extends ConsumerWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;
  final bool centerTitle;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final PreferredSizeWidget? bottom;

  const LumadDetailNavbar({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions,
    this.centerTitle = false,
    this.backgroundColor,
    this.foregroundColor,
    this.bottom,
  });

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 0.0),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCustomActive = ref.watch(customThemeAccentProvider);
    final navbarBg = backgroundColor ??
        (isCustomActive ? const Color(0xFF5C0E1E) : AppColors.forest800);
    final fgColor = foregroundColor ?? Colors.white;
    final canPop = Navigator.canPop(context);

    Widget? leadingWidget = leading;
    if (leadingWidget == null && canPop) {
      leadingWidget = IconButton(
        icon: const Icon(Icons.arrow_back),
        color: fgColor,
        tooltip: 'Back',
        onPressed: () => context.pop(),
      );
    }

    Widget titleWidget;
    if (subtitle != null && subtitle!.isNotEmpty) {
      titleWidget = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: centerTitle
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.h3.copyWith(
              color: fgColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: AppTypography.caption.copyWith(
              color: fgColor.withValues(alpha: 0.8),
              fontSize: 12,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
    } else {
      titleWidget = Text(
        title,
        style: AppTypography.h3.copyWith(
          color: fgColor,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
        overflow: TextOverflow.ellipsis,
      );
    }

    return AppBar(
      backgroundColor: navbarBg,
      foregroundColor: fgColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: centerTitle,
      automaticallyImplyLeading: leading == null,
      leading: leadingWidget,
      title: titleWidget,
      actions: actions,
      bottom: bottom,
    );
  }
}
