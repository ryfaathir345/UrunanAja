import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_status_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/sync_status_banner.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../expenses/domain/entities/debt_entity.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/domain/usecases/filter_expenses_usecase.dart';
import '../../../expenses/presentation/providers/expense_provider.dart';
import '../../../household/presentation/providers/household_provider.dart';
import '../../data/report_export_service.dart';
import '../../domain/usecases/compute_monthly_spending_usecase.dart';
import '../../domain/usecases/generate_report_export_usecase.dart';
import '../widgets/monthly_spending_chart_card.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  static const _filterUseCase = FilterExpensesUseCase();
  static const _chartUseCase = ComputeMonthlySpendingUseCase();
  static const _exportUseCase = GenerateReportExportUseCase();

  bool _isExporting = false;

  static const List<String> _categoryFilters = [
    'Semua',
    'Makanan',
    'Kebersihan',
    'Listrik dan Air',
    'Lainnya',
  ];

  static const List<({String label, DebtStatus? status})> _statusFilters = [
    (label: 'Semua', status: null),
    (label: 'Lunas', status: DebtStatus.lunas),
    (label: 'Menunggu konfirmasi', status: DebtStatus.menungguKonfirmasi),
    (label: 'Belum bayar', status: DebtStatus.belumBayar),
  ];

  ExpenseFilterCriteria _criteria = ExpenseFilterCriteria.empty;
  int _visibleLimit = FilterExpensesUseCase.pageSize;
  String? _dateRangeError;

  void _updateCriteria(ExpenseFilterCriteria next) {
    try {
      _filterUseCase.validateDateRange(next.startDate, next.endDate);
      setState(() {
        _criteria = next;
        _visibleLimit = FilterExpensesUseCase.pageSize;
        _dateRangeError = null;
      });
    } on ValidationFailure catch (e) {
      setState(() => _dateRangeError = e.message);
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? (_criteria.startDate ?? DateTime.now())
        : (_criteria.endDate ?? _criteria.startDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked == null || !mounted) return;

    final next = isStart
        ? _criteria.copyWith(startDate: picked)
        : _criteria.copyWith(endDate: picked);
    _updateCriteria(next);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).asData?.value;
    final hid = user?.householdId;
    final expenses =
        (hid != null
            ? ref.watch(householdExpensesStreamProvider(hid)).asData?.value
            : null) ??
        const <ExpenseEntity>[];
    final debts =
        (hid != null
            ? ref.watch(householdDebtsStreamProvider(hid)).asData?.value
            : null) ??
        const <DebtEntity>[];
    final members =
        (hid != null
            ? ref
                  .watch(currentHouseholdMembersStreamProvider(hid))
                  .asData
                  ?.value
            : null) ??
        const [];

    final payerMap = <String, String>{};
    for (final m in members) {
      payerMap[m.uid] = m.displayName;
    }
    for (final e in expenses) {
      payerMap.putIfAbsent(e.payerUid, () => e.payerName);
    }

    final totalMonthly = expenses.fold<int>(0, (sum, e) => sum + e.amountTotal);
    final totalSettledDebts = debts
        .where((d) => d.isSettled)
        .fold<int>(0, (sum, d) => sum + d.amount);
    final totalUnsettledDebts = debts
        .where((d) => !d.isSettled)
        .fold<int>(0, (sum, d) => sum + d.amount);

    final filteredExpenses = _filterUseCase.filter(
      expenses: expenses,
      debts: debts,
      criteria: _criteria,
    );
    final paged = _filterUseCase.paginate(
      items: filteredExpenses,
      limit: _visibleLimit,
    );

    final isOffline = ref.watch(isOnlineProvider).asData?.value == false;
    final hasPendingWrites =
        expenses.any((e) => e.hasPendingWrites) ||
        debts.any((d) => d.hasPendingWrites);
    final isFromCache =
        expenses.any((e) => e.isFromCache) || debts.any((d) => d.isFromCache);
    final household = hid != null
        ? ref.watch(currentHouseholdStreamProvider(hid)).asData?.value
        : null;
    final householdName = household?.name ?? 'Rumah Bersama';
    final currentMember = user == null
        ? null
        : members.where((m) => m.uid == user.id).firstOrNull;
    final isCoordinator =
        (currentMember?.isCoordinator ?? false) ||
        (user != null && household?.createdBy == user.id);
    final monthlySummary = _chartUseCase.compute(expenses: expenses);

    return Scaffold(
      appBar: AppBar(title: const Text('Laporan & Riwayat')),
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
            _ReportsSummaryCard(
              totalMonthly: totalMonthly,
              totalSettled: totalSettledDebts,
              totalUnsettled: totalUnsettledDebts,
            ),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(title: 'Grafik Pengeluaran Bulanan (P2-2)'),
            const SizedBox(height: AppSpacing.xs),
            MonthlySpendingChartCard(summary: monthlySummary),
            const SizedBox(height: AppSpacing.lg),
            const AppSectionHeader(
              title: 'Ekspor Laporan (P2-1)',
              subtitle: 'Bagikan ringkasan transaksi dalam format CSV (UTF-8) atau PDF.',
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(120, 48),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.buttonRadius,
                    ),
                  ),
                  onPressed: _isExporting
                      ? null
                      : () => _handleExport(
                          format: ReportExportFormat.csv,
                          householdName: householdName,
                          actorUid: user?.id ?? '',
                          actorName: user?.displayName ?? 'Anggota',
                          isCoordinator: isCoordinator,
                          filteredExpenses: filteredExpenses,
                          debts: debts,
                        ),
                  icon: const Icon(Icons.table_chart_outlined, size: 18),
                  label: const Text('Ekspor CSV'),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(120, 48),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.buttonRadius,
                    ),
                  ),
                  onPressed: _isExporting
                      ? null
                      : () => _handleExport(
                          format: ReportExportFormat.pdf,
                          householdName: householdName,
                          actorUid: user?.id ?? '',
                          actorName: user?.displayName ?? 'Anggota',
                          isCoordinator: isCoordinator,
                          filteredExpenses: filteredExpenses,
                          debts: debts,
                        ),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('Ekspor PDF'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(title: 'Riwayat Transaksi (P0-9)'),
            const SizedBox(height: AppSpacing.xs),
            _CategoryFilterRow(
              categories: _categoryFilters,
              activeCategory: _criteria.category ?? 'Semua',
              onSelected: (category) {
                _updateCriteria(
                  category == 'Semua'
                      ? _criteria.copyWith(clearCategory: true)
                      : _criteria.copyWith(category: category),
                );
              },
            ),
            const SizedBox(height: AppSpacing.xs),
            _StatusFilterRow(
              statuses: _statusFilters,
              activeStatus: _criteria.status,
              onSelected: (status) {
                _updateCriteria(
                  status == null
                      ? _criteria.copyWith(clearStatus: true)
                      : _criteria.copyWith(status: status),
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            _DateAndPayerFilters(
              startDate: _criteria.startDate,
              endDate: _criteria.endDate,
              selectedPayerUid: _criteria.payerUid,
              payerOptions: payerMap,
              dateRangeError: _dateRangeError,
              onPickStartDate: () => _pickDate(isStart: true),
              onPickEndDate: () => _pickDate(isStart: false),
              onPayerChanged: (uid) {
                _updateCriteria(
                  (uid == null || uid.isEmpty)
                      ? _criteria.copyWith(clearPayer: true)
                      : _criteria.copyWith(payerUid: uid),
                );
              },
            ),
            if (_criteria.hasActiveFilters) ...[
              const SizedBox(height: AppSpacing.sm),
              _ActiveFilterChips(
                criteria: _criteria,
                payerOptions: payerMap,
                onClearStartDate: () =>
                    _updateCriteria(_criteria.copyWith(clearStartDate: true)),
                onClearEndDate: () =>
                    _updateCriteria(_criteria.copyWith(clearEndDate: true)),
                onClearCategory: () =>
                    _updateCriteria(_criteria.copyWith(clearCategory: true)),
                onClearPayer: () =>
                    _updateCriteria(_criteria.copyWith(clearPayer: true)),
                onClearStatus: () =>
                    _updateCriteria(_criteria.copyWith(clearStatus: true)),
                onResetAll: () => _updateCriteria(ExpenseFilterCriteria.empty),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            if (paged.visibleItems.isEmpty)
              AppEmptyState(
                icon: Icons.filter_list_off,
                title: expenses.isEmpty
                    ? 'Belum ada transaksi.'
                    : 'Tidak ada transaksi sesuai filter.',
                description: expenses.isEmpty
                    ? 'Mulai catat pengeluaran bersama lewat tombol Catat di bawah.'
                    : 'Ubah rentang tanggal, kategori, pembayar, atau status filter.',
                actionLabel: expenses.isEmpty
                    ? 'Catat Pengeluaran'
                    : 'Reset Filter',
                onActionPressed: () {
                  if (expenses.isEmpty) {
                    context.push(RouteConstants.newExpense);
                  } else {
                    _updateCriteria(ExpenseFilterCriteria.empty);
                  }
                },
              )
            else ...[
              ...paged.visibleItems.map((expense) {
                final txDebts = debts
                    .where((d) => d.transactionId == expense.id)
                    .toList();
                final status = _mapDebtStatusToChip(
                  _filterUseCase.computeTransactionStatus(txDebts),
                );
                final isTxPending =
                    expense.hasPendingWrites ||
                    txDebts.any((d) => d.hasPendingWrites);

                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _TransactionHistoryTile(
                    expense: expense,
                    status: status,
                    hasPendingWrites: isTxPending,
                    onTap: () => context.push(
                      RouteConstants.expenseDetailPath(expense.id),
                    ),
                  ),
                );
              }),
              if (paged.hasMore) ...[
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _visibleLimit += FilterExpensesUseCase.pageSize;
                      });
                    },
                    icon: const Icon(Icons.expand_more, size: 18),
                    label: Text(
                      'Muat Lebih Banyak (${filteredExpenses.length - paged.visibleItems.length} tersisa)',
                    ),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 88),
          ],
        ),
      ),
    );
  }

  AppStatusType _mapDebtStatusToChip(DebtStatus status) {
    switch (status) {
      case DebtStatus.lunas:
        return AppStatusType.lunas;
      case DebtStatus.menungguKonfirmasi:
        return AppStatusType.menunggu;
      case DebtStatus.belumBayar:
        return AppStatusType.belumBayar;
    }
  }

  Future<void> _handleExport({
    required ReportExportFormat format,
    required String householdName,
    required String actorUid,
    required String actorName,
    required bool isCoordinator,
    required List<ExpenseEntity> filteredExpenses,
    required List<DebtEntity> debts,
  }) async {
    setState(() => _isExporting = true);
    try {
      final allowedExpenses = _exportUseCase.filterForActor(
        expenses: filteredExpenses,
        actorUid: actorUid,
        isCoordinator: isCoordinator,
      );
      final generator = ref.read(reportExportGeneratorProvider);
      final sharer = ref.read(reportExportSharerProvider);
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      if (format == ReportExportFormat.csv) {
        final bytes = generator.buildCsvBytes(
          expenses: allowedExpenses,
          debts: debts,
        );
        await sharer.shareBytes(
          bytes: bytes,
          fileName: 'laporan_urunanaja_$timestamp.csv',
          mimeType: 'text/csv',
          subject: 'Laporan CSV $householdName',
        );
      } else {
        final bytes = await generator.buildPdfBytes(
          householdName: householdName,
          exportedByName: actorName,
          expenses: allowedExpenses,
          debts: debts,
          startDate: _criteria.startDate,
          endDate: _criteria.endDate,
        );
        await sharer.shareBytes(
          bytes: bytes,
          fileName: 'laporan_urunanaja_$timestamp.pdf',
          mimeType: 'application/pdf',
          subject: 'Laporan PDF $householdName',
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Laporan ${format == ReportExportFormat.csv ? 'CSV' : 'PDF'} siap dibagikan.',
            ),
          ),
        );
    } on Failure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal mengekspor laporan: $e'),
            backgroundColor: AppColors.error,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }
}

class _ReportsSummaryCard extends StatelessWidget {
  final int totalMonthly;
  final int totalSettled;
  final int totalUnsettled;

  const _ReportsSummaryCard({
    required this.totalMonthly,
    required this.totalSettled,
    required this.totalUnsettled,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TOTAL PENGELUARAN BULAN INI',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurfaceVariant,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            CurrencyFormatter.formatRupiah(totalMonthly),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: AppColors.onSuccess,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Lunas: ${CurrencyFormatter.formatRupiah(totalSettled)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSuccess,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 16,
                    color: AppColors.onError,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Sisa: ${CurrencyFormatter.formatRupiah(totalUnsettled)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onError,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryFilterRow extends StatelessWidget {
  final List<String> categories;
  final String activeCategory;
  final ValueChanged<String> onSelected;

  const _CategoryFilterRow({
    required this.categories,
    required this.activeCategory,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: categories.map((filter) {
          final isSelected = activeCategory == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter),
              selected: isSelected,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              selectedColor: AppColors.primaryContainer,
              backgroundColor: AppColors.surface,
              labelStyle: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected ? AppColors.primary : AppColors.onSurface,
              ),
              side: BorderSide(
                color: isSelected ? AppColors.primary : AppColors.border,
                width: isSelected ? 1.5 : 1.0,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.chipRadius,
              ),
              onSelected: (selected) {
                if (selected) onSelected(filter);
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StatusFilterRow extends StatelessWidget {
  final List<({String label, DebtStatus? status})> statuses;
  final DebtStatus? activeStatus;
  final ValueChanged<DebtStatus?> onSelected;

  const _StatusFilterRow({
    required this.statuses,
    required this.activeStatus,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: statuses.map((item) {
          final isSelected = activeStatus == item.status;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(item.label),
              selected: isSelected,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              selectedColor: AppColors.primaryContainer,
              backgroundColor: AppColors.surface,
              onSelected: (_) => onSelected(item.status),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _DateAndPayerFilters extends StatelessWidget {
  final DateTime? startDate;
  final DateTime? endDate;
  final String? selectedPayerUid;
  final Map<String, String> payerOptions;
  final String? dateRangeError;
  final VoidCallback onPickStartDate;
  final VoidCallback onPickEndDate;
  final ValueChanged<String?> onPayerChanged;

  const _DateAndPayerFilters({
    required this.startDate,
    required this.endDate,
    required this.selectedPayerUid,
    required this.payerOptions,
    required this.dateRangeError,
    required this.onPickStartDate,
    required this.onPickEndDate,
    required this.onPayerChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(120, 48),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.inputRadius,
                ),
              ),
              onPressed: onPickStartDate,
              icon: const Icon(Icons.date_range_outlined, size: 18),
              label: Text(
                startDate == null
                    ? 'Dari Tanggal'
                    : DateFormatter.formatShortDate(startDate!),
              ),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(120, 48),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.inputRadius,
                ),
              ),
              onPressed: onPickEndDate,
              icon: const Icon(Icons.event_outlined, size: 18),
              label: Text(
                endDate == null
                    ? 'Sampai Tanggal'
                    : DateFormatter.formatShortDate(endDate!),
              ),
            ),
          ],
        ),
        if (dateRangeError != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              const Icon(Icons.error_outline, size: 16, color: AppColors.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  dateRangeError!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onError,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (payerOptions.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            key: ValueKey(selectedPayerUid ?? ''),
            initialValue: selectedPayerUid ?? '',
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Filter Pembayar',
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 12,
              ),
            ),
            items: [
              const DropdownMenuItem(value: '', child: Text('Semua Pembayar')),
              ...payerOptions.entries.map(
                (entry) => DropdownMenuItem(
                  value: entry.key,
                  child: Text(entry.value),
                ),
              ),
            ],
            onChanged: onPayerChanged,
          ),
        ],
      ],
    );
  }
}

class _ActiveFilterChips extends StatelessWidget {
  final ExpenseFilterCriteria criteria;
  final Map<String, String> payerOptions;
  final VoidCallback onClearStartDate;
  final VoidCallback onClearEndDate;
  final VoidCallback onClearCategory;
  final VoidCallback onClearPayer;
  final VoidCallback onClearStatus;
  final VoidCallback onResetAll;

  const _ActiveFilterChips({
    required this.criteria,
    required this.payerOptions,
    required this.onClearStartDate,
    required this.onClearEndDate,
    required this.onClearCategory,
    required this.onClearPayer,
    required this.onClearStatus,
    required this.onResetAll,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (criteria.startDate != null)
          InputChip(
            label: Text(
              'Dari: ${DateFormatter.formatShortDate(criteria.startDate!)}',
            ),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onDeleted: onClearStartDate,
          ),
        if (criteria.endDate != null)
          InputChip(
            label: Text(
              'Sampai: ${DateFormatter.formatShortDate(criteria.endDate!)}',
            ),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onDeleted: onClearEndDate,
          ),
        if (criteria.category != null && criteria.category != 'Semua')
          InputChip(
            label: Text('Kategori: ${criteria.category}'),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onDeleted: onClearCategory,
          ),
        if (criteria.payerUid != null && criteria.payerUid!.isNotEmpty)
          InputChip(
            label: Text(
              'Pembayar: ${payerOptions[criteria.payerUid] ?? criteria.payerUid}',
            ),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onDeleted: onClearPayer,
          ),
        if (criteria.status != null)
          InputChip(
            label: Text('Status: ${criteria.status!.label}'),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onDeleted: onClearStatus,
          ),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: onResetAll,
          child: const Text('Reset Semua'),
        ),
      ],
    );
  }
}

class _TransactionHistoryTile extends StatelessWidget {
  final ExpenseEntity expense;
  final AppStatusType status;
  final bool hasPendingWrites;
  final VoidCallback onTap;

  const _TransactionHistoryTile({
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
                  '${expense.category.label} • ${expense.payerName} • ${DateFormatter.formatShortDate(expense.createdAt)}',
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
