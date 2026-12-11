import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/features/expenses/domain/entities/debt_entity.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_category.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_entity.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_participant.dart';
import 'package:urunanaja/features/expenses/domain/entities/split_mode.dart';
import 'package:urunanaja/features/reports/data/report_export_service.dart';
import 'package:urunanaja/features/reports/domain/usecases/generate_report_export_usecase.dart';

void main() {
  const useCase = GenerateReportExportUseCase();

  final sampleExpenses = [
    ExpenseEntity(
      id: 'tx_1',
      householdId: 'kos_1',
      title: 'Beras, Telur, & Minyak',
      amountTotal: 120000,
      category: ExpenseCategory.makanan,
      storeName: 'Pasar Minggu',
      payerUid: 'u_bima',
      splitMode: SplitMode.equal,
      participants: const [
        ExpenseParticipant(uid: 'u_bima', displayName: 'Bima', share: 60000),
        ExpenseParticipant(uid: 'u_dinda', displayName: 'Dinda', share: 60000),
      ],
      participantUids: const ['u_bima', 'u_dinda'],
      createdBy: 'u_bima',
      createdAt: DateTime(2026, 12, 10),
    ),
    ExpenseEntity(
      id: 'tx_2',
      householdId: 'kos_1',
      title: 'Token Listrik',
      amountTotal: 50000,
      category: ExpenseCategory.listrikDanAir,
      payerUid: 'u_rizky',
      splitMode: SplitMode.equal,
      participants: const [
        ExpenseParticipant(uid: 'u_rizky', displayName: 'Rizky', share: 50000),
      ],
      participantUids: const ['u_rizky'],
      createdBy: 'u_rizky',
      createdAt: DateTime(2026, 12, 9),
    ),
  ];

  final sampleDebts = [
    DebtEntity(
      id: 'tx_1_u_dinda',
      transactionId: 'tx_1',
      householdId: 'kos_1',
      fromUid: 'u_dinda',
      toUid: 'u_bima',
      amount: 60000,
      status: DebtStatus.lunas,
      createdAt: DateTime(2026, 12, 10),
    ),
  ];

  group('GenerateReportExportUseCase & PDF Builder (P2-1 & DEC-026)', () {
    test('filterForActor membatasi anggota biasa hanya ke datanya sendiri', () {
      final forCoord = useCase.filterForActor(
        expenses: sampleExpenses,
        actorUid: 'u_bima',
        isCoordinator: true,
      );
      expect(forCoord.length, 2);

      final forMember = useCase.filterForActor(
        expenses: sampleExpenses,
        actorUid: 'u_dinda',
        isCoordinator: false,
      );
      expect(forMember.length, 1);
      expect(forMember.single.id, 'tx_1');
    });

    test(
      'buildCsv memakai koma, quote field berkoma, dan nominal tanpa simbol',
      () {
        final csv = useCase.buildCsv(
          expenses: sampleExpenses,
          debts: sampleDebts,
        );
        final lines = csv.trim().split('\n');
        expect(
          lines.first,
          'Tanggal,Judul,Kategori,Toko,Pembayar,Nominal,Status',
        );
        expect(lines[1], contains('"Beras, Telur, & Minyak"'));
        expect(lines[1], contains(',120000,'));
        expect(lines[1], isNot(contains('Rp')));
      },
    );

    test('buildPdfBytes menghasilkan berkas PDF valid', () async {
      const generator = ReportExportGenerator();
      final pdfBytes = await generator.buildPdfBytes(
        householdName: 'Kontrakan Melati',
        exportedByName: 'Bima',
        expenses: sampleExpenses,
        debts: sampleDebts,
      );

      expect(pdfBytes.length, greaterThan(100));
      expect(ascii.decode(pdfBytes.take(5).toList()), '%PDF-');
    });

    test('melempar ValidationFailure bila tidak ada data untuk diekspor', () {
      expect(
        () => useCase.buildCsv(expenses: const [], debts: const []),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });
}
