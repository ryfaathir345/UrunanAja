import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/features/expenses/domain/entities/debt_entity.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_category.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_entity.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_participant.dart';
import 'package:urunanaja/features/expenses/domain/entities/split_mode.dart';
import 'package:urunanaja/features/expenses/domain/usecases/filter_expenses_usecase.dart';

void main() {
  const useCase = FilterExpensesUseCase();

  ExpenseEntity makeExpense({
    required String id,
    required ExpenseCategory category,
    required String payerUid,
    required String payerName,
    required DateTime createdAt,
  }) {
    return ExpenseEntity(
      id: id,
      householdId: 'kos_1',
      title: 'Belanja $id',
      amountTotal: 100000,
      category: category,
      payerUid: payerUid,
      splitMode: SplitMode.equal,
      participants: [
        ExpenseParticipant(uid: payerUid, displayName: payerName, share: 50000),
        const ExpenseParticipant(
          uid: 'u_other',
          displayName: 'Anggota',
          share: 50000,
        ),
      ],
      participantUids: [payerUid, 'u_other'],
      createdBy: payerUid,
      createdAt: createdAt,
    );
  }

  DebtEntity makeDebt({required String txId, required DebtStatus status}) {
    return DebtEntity(
      id: '${txId}_u_other',
      transactionId: txId,
      householdId: 'kos_1',
      fromUid: 'u_other',
      toUid: 'u_bima',
      amount: 50000,
      status: status,
      createdAt: DateTime(2026, 12, 1),
    );
  }

  final sampleExpenses = [
    makeExpense(
      id: 'tx1',
      category: ExpenseCategory.makanan,
      payerUid: 'u_bima',
      payerName: 'Bima',
      createdAt: DateTime(2026, 11, 10),
    ),
    makeExpense(
      id: 'tx2',
      category: ExpenseCategory.listrikDanAir,
      payerUid: 'u_dinda',
      payerName: 'Dinda',
      createdAt: DateTime(2026, 12, 1),
    ),
    makeExpense(
      id: 'tx3',
      category: ExpenseCategory.kebersihan,
      payerUid: 'u_bima',
      payerName: 'Bima',
      createdAt: DateTime(2026, 12, 5),
    ),
  ];

  final sampleDebts = [
    makeDebt(txId: 'tx1', status: DebtStatus.lunas),
    makeDebt(txId: 'tx2', status: DebtStatus.belumBayar),
    makeDebt(txId: 'tx3', status: DebtStatus.menungguKonfirmasi),
  ];

  group('FilterExpensesUseCase (PRD P0-9)', () {
    test('Positif: Filter kategori, pembayar, status, & rentang tanggal', () {
      final byCategory = useCase.filter(
        expenses: sampleExpenses,
        debts: sampleDebts,
        criteria: const ExpenseFilterCriteria(category: 'Makanan'),
      );
      expect(byCategory.map((e) => e.id), ['tx1']);

      final byPayer = useCase.filter(
        expenses: sampleExpenses,
        debts: sampleDebts,
        criteria: const ExpenseFilterCriteria(payerUid: 'u_dinda'),
      );
      expect(byPayer.map((e) => e.id), ['tx2']);

      final byStatus = useCase.filter(
        expenses: sampleExpenses,
        debts: sampleDebts,
        criteria: const ExpenseFilterCriteria(
          status: DebtStatus.menungguKonfirmasi,
        ),
      );
      expect(byStatus.map((e) => e.id), ['tx3']);

      final byDateRange = useCase.filter(
        expenses: sampleExpenses,
        debts: sampleDebts,
        criteria: ExpenseFilterCriteria(
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2026, 12, 5),
        ),
      );
      expect(byDateRange.map((e) => e.id), ['tx2', 'tx3']);
    });

    test('Positif: Pagination membatasi 20 item per halaman', () {
      final items = List.generate(
        25,
        (i) => makeExpense(
          id: 'tx_$i',
          category: ExpenseCategory.lainnya,
          payerUid: 'u_bima',
          payerName: 'Bima',
          createdAt: DateTime(2026, 12, 1),
        ),
      );

      final page1 = useCase.paginate(
        items: items,
        limit: FilterExpensesUseCase.pageSize,
      );
      expect(page1.visibleItems.length, 20);
      expect(page1.hasMore, isTrue);

      final page2 = useCase.paginate(
        items: items,
        limit: FilterExpensesUseCase.pageSize * 2,
      );
      expect(page2.visibleItems.length, 25);
      expect(page2.hasMore, isFalse);
    });

    test('Negatif: Tanggal awal setelah tanggal akhir ditolak', () {
      expect(
        () => useCase.filter(
          expenses: sampleExpenses,
          debts: sampleDebts,
          criteria: ExpenseFilterCriteria(
            startDate: DateTime(2026, 12, 10),
            endDate: DateTime(2026, 12, 1),
          ),
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('Negatif: Rentang tanggal lebih dari 12 bulan ditolak', () {
      expect(
        () => useCase.filter(
          expenses: sampleExpenses,
          debts: sampleDebts,
          criteria: ExpenseFilterCriteria(
            startDate: DateTime(2025, 1, 1),
            endDate: DateTime(2026, 1, 2),
          ),
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });
}
