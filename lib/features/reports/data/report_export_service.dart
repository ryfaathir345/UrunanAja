import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../expenses/domain/entities/debt_entity.dart';
import '../../expenses/domain/entities/expense_entity.dart';
import '../domain/usecases/generate_report_export_usecase.dart';

enum ReportExportFormat { csv, pdf }

abstract class ReportExportSharer {
  Future<void> shareBytes({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required String subject,
  });
}

class SharePlusReportExportSharer implements ReportExportSharer {
  const SharePlusReportExportSharer();

  @override
  Future<void> shareBytes({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required String subject,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: mimeType)],
        subject: subject,
      ),
    );
  }
}

class ReportExportGenerator {
  static const GenerateReportExportUseCase _useCase =
      GenerateReportExportUseCase();

  const ReportExportGenerator();

  Uint8List buildCsvBytes({
    required List<ExpenseEntity> expenses,
    required List<DebtEntity> debts,
  }) {
    final csv = _useCase.buildCsv(expenses: expenses, debts: debts);
    return Uint8List.fromList(utf8.encode(csv));
  }

  Future<Uint8List> buildPdfBytes({
    required String householdName,
    required String exportedByName,
    required List<ExpenseEntity> expenses,
    required List<DebtEntity> debts,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final rows = _useCase.buildRows(expenses: expenses, debts: debts);
    final totalAmount = expenses.fold<int>(0, (sum, e) => sum + e.amountTotal);

    final periodLabel = (startDate != null && endDate != null)
        ? '${DateFormatter.formatShortDate(startDate)} - ${DateFormatter.formatShortDate(endDate)}'
        : (startDate != null
              ? 'Mulai ${DateFormatter.formatShortDate(startDate)}'
              : (endDate != null
                    ? 'Sampai ${DateFormatter.formatShortDate(endDate)}'
                    : 'Semua Periode'));

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text(
            'Laporan Pengeluaran - $householdName',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Periode: $periodLabel | Diekspor oleh: $exportedByName',
            style: const pw.TextStyle(fontSize: 11),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Total Pengeluaran: ${CurrencyFormatter.formatRupiah(totalAmount)} (${rows.length} transaksi)',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headers: const [
              'Tanggal',
              'Judul',
              'Kategori',
              'Pembayar',
              'Nominal',
              'Status',
            ],
            data: rows
                .map(
                  (r) => [
                    r.dateLabel,
                    r.title,
                    r.category,
                    r.payerName,
                    CurrencyFormatter.formatRupiah(r.amountTotal),
                    r.statusLabel,
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );

    return doc.save();
  }
}

final reportExportSharerProvider = Provider<ReportExportSharer>((ref) {
  return const SharePlusReportExportSharer();
});

final reportExportGeneratorProvider = Provider<ReportExportGenerator>((ref) {
  return const ReportExportGenerator();
});
