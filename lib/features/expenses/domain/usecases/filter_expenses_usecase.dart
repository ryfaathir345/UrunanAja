import '../../../../core/errors/failures.dart';
import '../entities/debt_entity.dart';
import '../entities/expense_entity.dart';

class ExpenseFilterCriteria {
  final DateTime? startDate;
  final DateTime? endDate;
  final String? category;
  final String? payerUid;
  final DebtStatus? status;

  const ExpenseFilterCriteria({
    this.startDate,
    this.endDate,
    this.category,
    this.payerUid,
    this.status,
  });

  static const empty = ExpenseFilterCriteria();

  bool get hasActiveFilters =>
      startDate != null ||
      endDate != null ||
      (category != null && category != 'Semua') ||
      (payerUid != null && payerUid!.isNotEmpty) ||
      status != null;

  ExpenseFilterCriteria copyWith({
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? endDate,
    bool clearEndDate = false,
    String? category,
    bool clearCategory = false,
    String? payerUid,
    bool clearPayer = false,
    DebtStatus? status,
    bool clearStatus = false,
  }) {
    return ExpenseFilterCriteria(
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      category: clearCategory ? null : (category ?? this.category),
      payerUid: clearPayer ? null : (payerUid ?? this.payerUid),
      status: clearStatus ? null : (status ?? this.status),
    );
  }
}

/// Use case domain murni untuk menyaring riwayat transaksi (PRD P0-9):
/// - Validasi rentang tanggal (start <= end, maksimal 12 bulan).
/// - Kombinasi filter tanggal, kategori, pembayar, dan status pelunasan.
/// - Pagination per 20 item.
class FilterExpensesUseCase {
  static const int pageSize = 20;

  const FilterExpensesUseCase();

  void validateDateRange(DateTime? startDate, DateTime? endDate) {
    if (startDate == null || endDate == null) return;

    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);

    if (start.isAfter(end)) {
      throw const ValidationFailure(
        'Tanggal awal tidak boleh setelah tanggal akhir.',
      );
    }

    final maxEnd = DateTime(start.year + 1, start.month, start.day);
    if (end.isAfter(maxEnd)) {
      throw const ValidationFailure(
        'Rentang tanggal maksimal 12 bulan per pencarian.',
      );
    }
  }

  DebtStatus computeTransactionStatus(List<DebtEntity> txDebts) {
    if (txDebts.isEmpty) return DebtStatus.lunas;
    if (txDebts.every((d) => d.isSettled)) return DebtStatus.lunas;
    if (txDebts.any((d) => d.isUnpaid)) return DebtStatus.belumBayar;
    return DebtStatus.menungguKonfirmasi;
  }

  List<ExpenseEntity> filter({
    required List<ExpenseEntity> expenses,
    required List<DebtEntity> debts,
    required ExpenseFilterCriteria criteria,
  }) {
    validateDateRange(criteria.startDate, criteria.endDate);

    final startBoundary = criteria.startDate == null
        ? null
        : DateTime(
            criteria.startDate!.year,
            criteria.startDate!.month,
            criteria.startDate!.day,
          );
    final endBoundary = criteria.endDate == null
        ? null
        : DateTime(
            criteria.endDate!.year,
            criteria.endDate!.month,
            criteria.endDate!.day,
            23,
            59,
            59,
            999,
          );

    final debtsByTx = <String, List<DebtEntity>>{};
    if (criteria.status != null) {
      for (final debt in debts) {
        debtsByTx.putIfAbsent(debt.transactionId, () => []).add(debt);
      }
    }

    return expenses.where((expense) {
      final createdLocal = expense.createdAt.toLocal();
      if (startBoundary != null && createdLocal.isBefore(startBoundary)) {
        return false;
      }
      if (endBoundary != null && createdLocal.isAfter(endBoundary)) {
        return false;
      }
      if (criteria.category != null &&
          criteria.category != 'Semua' &&
          expense.category.label != criteria.category) {
        return false;
      }
      if (criteria.payerUid != null &&
          criteria.payerUid!.isNotEmpty &&
          expense.payerUid != criteria.payerUid) {
        return false;
      }
      if (criteria.status != null) {
        final txStatus = computeTransactionStatus(
          debtsByTx[expense.id] ?? const [],
        );
        if (txStatus != criteria.status) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  ({List<ExpenseEntity> visibleItems, bool hasMore}) paginate({
    required List<ExpenseEntity> items,
    required int limit,
  }) {
    if (items.length <= limit) {
      return (visibleItems: items, hasMore: false);
    }
    return (visibleItems: items.sublist(0, limit), hasMore: true);
  }
}
