import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';

enum AppStatusType { lunas, belumBayar, menunggu, menungguSinkron }

class AppStatusChip extends StatelessWidget {
  final AppStatusType status;
  final String? customLabel;

  const AppStatusChip({super.key, required this.status, this.customLabel});

  @override
  Widget build(BuildContext context) {
    final (label, iconData, bgColor, borderColor, textColor) = switch (status) {
      AppStatusType.lunas => (
        customLabel ?? 'Lunas',
        Icons.check_circle_outline,
        AppColors.successContainer,
        AppColors.successBorder,
        AppColors.onSuccess,
      ),
      AppStatusType.belumBayar => (
        customLabel ?? 'Belum Bayar',
        Icons.error_outline,
        AppColors.errorContainer,
        AppColors.errorBorder,
        AppColors.onError,
      ),
      AppStatusType.menunggu => (
        customLabel ?? 'Menunggu',
        Icons.schedule,
        AppColors.warningContainer,
        AppColors.warningBorder,
        AppColors.onWarning,
      ),
      AppStatusType.menungguSinkron => (
        customLabel ?? 'Menunggu Sinkron',
        Icons.cloud_off_outlined,
        AppColors.background,
        AppColors.border,
        AppColors.onSurfaceVariant,
      ),
    };

    return Semantics(
      label: 'Status: $label',
      child: Container(
        constraints: const BoxConstraints(minHeight: 28),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: AppRadius.chipRadius,
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(iconData, size: 14, color: textColor),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
