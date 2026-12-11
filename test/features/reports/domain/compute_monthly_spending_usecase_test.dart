import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_category.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_entity.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_participant.dart';
import 'package:urunanaja/features/expenses/domain/entities/split_mode.dart';
import 'package:urunanaja/features/reports/domain/usecases/compute_monthly_spending_usecase.dart';

void main() {
  const useCase = ComputeMonthlySpendingUseCase();

  ExpenseEntity makeExpense(
    String id,
    DateTime createdAt,
    int amount,
    ExpenseCategory category,
  ) {
    return ExpenseEntity(
      id: id,
      householdId: 'kos_1',
      title: 'Item $id',
      amountTotal: amount,
      category: category,
      payerUid: 'u_bima',
      splitMode: SplitMode.equal,
      participants: const [
        ExpenseParticipant(uid: 'u_bima', displayName: 'Bima', share: 10000),
      ],
      participantUids: const ['u_bima'],
      createdBy: 'u_bima',
      createdAt: createdAt,
    );
  }

  group('ComputeMonthlySpendingUseCase (P2-2)', () {
    test(
      'menghitung bucket 6 bulan terakhir per kategori & abaikan >6 bulan',
      () {
        final refDate = DateTime(2026, 12, 11);
        final expenses = [
          makeExpense(
            'e1',
            DateTime(2026, 12, 5),
            50000,
            ExpenseCategory.makanan,
          ),
          makeExpense(
            'e2',
            DateTime(2026, 12, 8),
            30000,
            ExpenseCategory.kebersihan,
          ),
          makeExpense(
            'e3',
            DateTime(2026, 7, 15),
            100000,
            ExpenseCategory.listrikDanAir,
          ),
          // Bulan ke-7 lalu (Juni 2026) harus diabaikan
          makeExpense(
            'e_old',
            DateTime(2026, 6, 20),
            999000,
            ExpenseCategory.lainnya,
          ),
        ];

        final summary = useCase.compute(
          expenses: expenses,
          referenceDate: refDate,
        );

        expect(summary.buckets.length, 6);
        expect(summary.buckets.first.shortLabel, 'Jul');
        expect(summary.buckets.last.shortLabel, 'Des');
        expect(summary.buckets.last.totalAmount, 80000);
        expect(summary.buckets.last.byCategory[ExpenseCategory.makanan], 50000);
        expect(summary.buckets.first.totalAmount, 100000);
        expect(summary.maxMonthlyTotal, 100000);
        expect(summary.sixMonthTotal, 180000);
        expect(summary.hasAnySpending, isTrue);
      },
    );

    test('hasAnySpending bernilai false jika transaksi kosong', () {
      final summary = useCase.compute(
        expenses: const [],
        referenceDate: DateTime(2026, 12, 11),
      );
      expect(summary.hasAnySpending, isFalse);
      expect(summary.sixMonthTotal, 0);
      expect(summary.buckets.length, 6);
    });
  });
}
