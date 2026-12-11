import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../expenses/domain/entities/expense_category.dart';
import '../../domain/usecases/compute_monthly_spending_usecase.dart';

/// Kartu grafik batang pengeluaran 6 bulan terakhir per kategori (PRD P2-2).
class MonthlySpendingChartCard extends StatelessWidget {
  final MonthlySpendingSummary summary;

  const MonthlySpendingChartCard({super.key, required this.summary});

  static Color _colorForCategory(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.makanan:
        return AppColors.primary;
      case ExpenseCategory.listrikDanAir:
        return AppColors.info;
      case ExpenseCategory.kebersihan:
        return AppColors.warning;
      case ExpenseCategory.lainnya:
        return AppColors.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!summary.hasAnySpending) {
      return const AppEmptyState(
        icon: Icons.bar_chart_outlined,
        title: 'Belum ada data grafik bulanan.',
        description: 'Catat transaksi pengeluaran agar tren 6 bulan terakhir per kategori muncul di sini.',
      );
    }

    const barMaxHeight = 112.0;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tren 6 Bulan Terakhir',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              Text(
                CurrencyFormatter.formatRupiah(summary.sixMonthTotal),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 164,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: summary.buckets.map((bucket) {
                final ratio = summary.maxMonthlyTotal > 0
                    ? bucket.totalAmount / summary.maxMonthlyTotal
                    : 0.0;
                final totalBarHeight = bucket.totalAmount > 0
                    ? (barMaxHeight * ratio).clamp(8.0, barMaxHeight)
                    : 4.0;

                return Expanded(
                  child: Semantics(
                    label:
                        'Bulan ${bucket.shortLabel}: ${CurrencyFormatter.formatRupiah(bucket.totalAmount)}',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              bucket.totalAmount == 0
                                  ? '-'
                                  : _compactAmount(bucket.totalAmount),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurfaceVariant,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: const BorderRadius.all(
                              Radius.circular(AppRadius.sm),
                            ),
                            child: Container(
                              width: 24,
                              height: totalBarHeight,
                              color: AppColors.border,
                              child: bucket.totalAmount == 0
                                  ? null
                                  : Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: ExpenseCategory.values.map((
                                        cat,
                                      ) {
                                        final catValue =
                                            bucket.byCategory[cat] ?? 0;
                                        if (catValue <= 0) {
                                          return const SizedBox.shrink();
                                        }
                                        final segHeight =
                                            totalBarHeight *
                                            (catValue / bucket.totalAmount);
                                        return Container(
                                          width: double.infinity,
                                          height: segHeight,
                                          color: _colorForCategory(cat),
                                        );
                                      }).toList(),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              bucket.shortLabel,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: ExpenseCategory.values.map((cat) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: _colorForCategory(cat),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    cat.label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  String _compactAmount(int amount) {
    if (amount >= 1000000) {
      final jt = (amount / 1000000).toStringAsFixed(1);
      return '${jt}jt';
    }
    if (amount >= 1000) {
      final rb = (amount / 1000).round();
      return '${rb}rb';
    }
    return amount.toString();
  }
}
