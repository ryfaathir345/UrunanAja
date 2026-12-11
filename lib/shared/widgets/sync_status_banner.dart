import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_formatter.dart';

/// Banner status sinkronisasi Firestore & konektivitas perangkat (PRD P1-2).
/// Menampilkan `"Menunggu sinkron"` saat ada tulis lokal yang belum terkirim ke server,
/// atau `"Data terakhir disinkron"` saat perangkat offline / membaca cache lokal.
class SyncStatusBanner extends StatelessWidget {
  final bool isOffline;
  final bool isFromCache;
  final bool hasPendingWrites;
  final DateTime? lastSyncedAt;

  const SyncStatusBanner({
    super.key,
    required this.isOffline,
    required this.isFromCache,
    required this.hasPendingWrites,
    this.lastSyncedAt,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasPendingWrites && !isOffline && !isFromCache) {
      return const SizedBox.shrink();
    }

    final isPending = hasPendingWrites;
    final bgColor = isPending ? AppColors.warningContainer : AppColors.surface;
    final borderColor = isPending ? AppColors.warningBorder : AppColors.border;
    final iconColor = isPending
        ? AppColors.onWarning
        : AppColors.onSurfaceVariant;
    final titleColor = isPending ? AppColors.onWarning : AppColors.onSurface;
    final iconData = isPending
        ? Icons.cloud_upload_outlined
        : Icons.cloud_off_outlined;

    final titleText = isPending
        ? 'Menunggu sinkron'
        : 'Data terakhir disinkron';
    final syncedTimeLabel = lastSyncedAt != null
        ? ' (${DateFormatter.formatDateTime(lastSyncedAt!)})'
        : '';
    final subtitleText = isPending
        ? 'Perubahan tersimpan di perangkat dan akan otomatis dikirim saat terhubung.'
        : 'Menampilkan data cache perangkat$syncedTimeLabel.';

    return Semantics(
      liveRegion: true,
      label: '$titleText. $subtitleText',
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: AppRadius.cardRadius,
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(iconData, size: 18, color: iconColor),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleText,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitleText,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
