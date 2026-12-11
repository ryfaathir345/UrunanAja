import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_constants.dart';
import '../../../../core/network/network_status_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/sync_status_banner.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../household/presentation/providers/household_provider.dart';
import '../../domain/entities/debt_entity.dart';
import '../../domain/entities/expense_entity.dart';
import '../providers/expense_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).asData?.value;
    final hid = user?.householdId;
    final householdAsync = hid != null
        ? ref.watch(currentHouseholdStreamProvider(hid))
        : null;
    final expensesAsync = hid != null
        ? ref.watch(householdExpensesStreamProvider(hid))
        : null;
    final debtsAsync = hid != null
        ? ref.watch(householdDebtsStreamProvider(hid))
        : null;

    final householdName =
        householdAsync?.asData?.value?.name ?? 'Kost Gracia 2';
    final displayName = user?.displayName ?? 'Bima Prasetyo';
    final expenses = expensesAsync?.asData?.value ?? const <ExpenseEntity>[];
    final debts = debtsAsync?.asData?.value ?? const <DebtEntity>[];
    final isOffline = ref.watch(isOnlineProvider).asData?.value == false;
    final hasPendingWrites =
        expenses.any((e) => e.hasPendingWrites) ||
        debts.any((d) => d.hasPendingWrites);
    final isFromCache =
        expenses.any((e) => e.isFromCache) || debts.any((d) => d.isFromCache);

    final balance = user != null
        ? UserBalanceSummary.fromDebts(debts: debts, userUid: user.id)
        : UserBalanceSummary.empty;

    final recentExpenses = expenses.take(5).toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              householdName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              'Halo, $displayName',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none_outlined),
            tooltip: 'Notifikasi',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Belum ada notifikasi baru saat ini.'),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageMargin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSpacing.md),
            SyncStatusBanner(
              isOffline: isOffline,
              isFromCache: isFromCache,
              hasPendingWrites: hasPendingWrites,
            ),
            _BalanceHeroCard(balance: balance),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(title: 'Akses Cepat'),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _QuickActionTile(
                  icon: Icons.add_card_outlined,
                  label: 'Catat',
                  color: AppColors.primary,
                  onTap: () => context.push(RouteConstants.newExpense),
                ),
                _QuickActionTile(
                  icon: Icons.cleaning_services_outlined,
                  label: 'Jadwal',
                  color: AppColors.warning,
                  onTap: () => context.go(RouteConstants.chores),
                ),
                _QuickActionTile(
                  icon: Icons.assessment_outlined,
                  label: 'Riwayat',
                  color: AppColors.info,
                  onTap: () => context.go(RouteConstants.reports),
                ),
                _QuickActionTile(
                  icon: Icons.group_outlined,
                  label: 'Rumah',
                  color: AppColors.onSurface,
                  onTap: () => context.go(RouteConstants.profile),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            AppSectionHeader(
              title: 'Transaksi Terkini',
              action: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => context.go(RouteConstants.reports),
                child: const Text('Lihat Semua'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (recentExpenses.isEmpty)
              AppEmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Belum ada transaksi.',
                description: 'Catat patungan pertama di rumah ini agar saldo utang-piutang tercatat transparan.',
                actionLabel: 'Catat Pengeluaran',
                onActionPressed: () => context.push(RouteConstants.newExpense),
              )
            else
              ...recentExpenses.map((expense) {
                final txDebts = debts
                    .where((d) => d.transactionId == expense.id)
                    .toList();
                final status = _computeTxStatus(txDebts);
                final isTxPending =
                    expense.hasPendingWrites ||
                    txDebts.any((d) => d.hasPendingWrites);

                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _ExpenseListTile(
                    expense: expense,
                    status: status,
                    hasPendingWrites: isTxPending,
                    onTap: () => context.push(
                      RouteConstants.expenseDetailPath(expense.id),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 88),
          ],
        ),
      ),
    );
  }

  AppStatusType _computeTxStatus(List<DebtEntity> txDebts) {
    if (txDebts.isEmpty) return AppStatusType.lunas;
    if (txDebts.every((d) => d.isSettled)) return AppStatusType.lunas;
    if (txDebts.any((d) => d.isUnpaid)) return AppStatusType.belumBayar;
    return AppStatusType.menunggu;
  }
}

class _BalanceHeroCard extends StatelessWidget {
  final UserBalanceSummary balance;

  const _BalanceHeroCard({required this.balance});

  @override
  Widget build(BuildContext context) {
    final pendingCount =
        balance.activeUnpaidCount + balance.awaitingConfirmationCount;

    return AppCard(
      color: AppColors.onSurface,
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'TOTAL UTANG SAYA',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkHighlightTeal,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.onPrimary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$pendingCount tagihan',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.onPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            CurrencyFormatter.formatRupiah(balance.totalOwed),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: AppColors.onPrimary,
              letterSpacing: -0.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Total piutang teman ke saya: ${CurrencyFormatter.formatRupiah(balance.totalReceivable)}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.darkSubtitle,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64, minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpenseListTile extends StatelessWidget {
  final ExpenseEntity expense;
  final AppStatusType status;
  final bool hasPendingWrites;
  final VoidCallback onTap;

  const _ExpenseListTile({
    required this.expense,
    required this.status,
    this.hasPendingWrites = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      borderRadius: const BorderRadius.all(
        Radius.circular(AppRadius.transactionRow),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.receipt_outlined,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${expense.category.label} • Dibayar ${expense.payerName}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatter.formatRupiah(expense.amountTotal),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              AppStatusChip(status: status),
              if (hasPendingWrites) ...[
                const SizedBox(height: 4),
                const AppStatusChip(status: AppStatusType.menungguSinkron),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
