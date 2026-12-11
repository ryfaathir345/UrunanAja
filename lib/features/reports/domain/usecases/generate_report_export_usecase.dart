import '../../../../core/errors/failures.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../expenses/domain/entities/debt_entity.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/domain/usecases/filter_expenses_usecase.dart';

class ReportExportRow {
  final String dateLabel;
  final String title;
  final String category;
  final String storeName;
  final String payerName;
  final int amountTotal;
  final String statusLabel;

  const ReportExportRow({
    required this.dateLabel,
    required this.title,
    required this.category,
    required this.storeName,
    required this.payerName,
    required this.amountTotal,
    required this.statusLabel,
  });
}

/// Use case domain murni untuk ekspor laporan CSV & model data PDF (PRD P2-1 & DEC-026).
class GenerateReportExportUseCase {
  static const FilterExpensesUseCase _filterUseCase = FilterExpensesUseCase();

  const GenerateReportExportUseCase();

  /// PRD Bab 6.P: Anggota biasa hanya dapat mengekspor data dirinya,
  /// koordinator dapat mengekspor seluruh transaksi rumah.
  List<ExpenseEntity> filterForActor({
    required List<ExpenseEntity> expenses,
    required String actorUid,
    required bool isCoordinator,
  }) {
    if (isCoordinator) {
      return List.unmodifiable(expenses);
    }
    return expenses
        .where(
          (e) => e.payerUid == actorUid || e.participantUids.contains(actorUid),
        )
        .toList();
  }

  List<ReportExportRow> buildRows({
    required List<ExpenseEntity> expenses,
    required List<DebtEntity> debts,
  }) {
    if (expenses.isEmpty) {
      throw const ValidationFailure(
        'Belum ada transaksi untuk diekspor pada filter saat ini.',
      );
    }

    return expenses.map((expense) {
      final txDebts = debts
          .where((d) => d.transactionId == expense.id)
          .toList();
      final status = _filterUseCase.computeTransactionStatus(txDebts);
      return ReportExportRow(
        dateLabel: DateFormatter.formatShortDate(expense.createdAt),
        title: expense.title,
        category: expense.category.label,
        storeName: expense.storeName ?? '-',
        payerName: expense.payerName,
        amountTotal: expense.amountTotal,
        statusLabel: status.label,
      );
    }).toList();
  }

  /// CSV UTF-8 dengan pemisah koma dan nominal angka bulat tanpa simbol (PRD P2-1).
  String buildCsv({
    required List<ExpenseEntity> expenses,
    required List<DebtEntity> debts,
  }) {
    final rows = buildRows(expenses: expenses, debts: debts);
    final buffer = StringBuffer()
      ..writeln('Tanggal,Judul,Kategori,Toko,Pembayar,Nominal,Status');

    for (final row in rows) {
      buffer.writeln(
        [
          _escapeCsv(row.dateLabel),
          _escapeCsv(row.title),
          _escapeCsv(row.category),
          _escapeCsv(row.storeName),
          _escapeCsv(row.payerName),
          row.amountTotal.toString(),
          _escapeCsv(row.statusLabel),
        ].join(','),
      );
    }
    return buffer.toString();
  }

  String _escapeCsv(String value) {
    final needsQuotes =
        value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) return value;
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}
