import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? color;
  final Border? border;
  final BorderRadius? borderRadius;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.color,
    this.border,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBorderRadius = borderRadius ?? AppRadius.cardRadius;
    final effectiveColor = color ?? AppColors.surface;
    final borderSide = border != null
        ? BorderSide(color: border!.top.color, width: border!.top.width)
        : const BorderSide(color: AppColors.border, width: 1);

    Widget content = Padding(
      padding: padding ?? const EdgeInsets.all(AppSpacing.cardPadding),
      child: child,
    );

    if (onTap != null) {
      content = InkWell(
        onTap: onTap,
        borderRadius: effectiveBorderRadius,
        child: content,
      );
    }

    return Material(
      color: effectiveColor,
      shape: RoundedRectangleBorder(
        borderRadius: effectiveBorderRadius,
        side: borderSide,
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }
}
