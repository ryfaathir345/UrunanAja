import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/features/expenses/domain/entities/debt_entity.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_entity.dart';
import 'package:urunanaja/features/expenses/domain/repositories/expense_repository.dart';
import 'package:urunanaja/features/expenses/domain/usecases/settle_debt_usecase.dart';
import 'package:urunanaja/features/expenses/presentation/providers/expense_provider.dart';

class _FakeExpenseRepository implements ExpenseRepository {
  bool markPaidCalled = false;
  bool confirmSettledCalled = false;

  @override
  Future<void> markDebtAsPaid({
    required String householdId,
    required String debtId,
    required String actorUid,
  }) async {
    markPaidCalled = true;
  }

  @override
  Future<void> confirmDebtSettled({
    required String householdId,
    required String debtId,
    required String actorUid,
  }) async {
    confirmSettledCalled = true;
  }

  @override
  Future<ExpenseEntity> createExpense(CreateExpenseParams params) =>
      throw UnimplementedError();

  @override
  Future<String?> getReceiptDownloadUrl({
    required String householdId,
    required String transactionId,
  }) => throw UnimplementedError();

  @override
  Stream<List<DebtEntity>> watchDebtsForTransaction({
    required String householdId,
    required String transactionId,
  }) => const Stream.empty();

  @override
  Stream<ExpenseEntity?> watchExpenseById({
    required String householdId,
    required String transactionId,
  }) => const Stream.empty();

  @override
  Stream<List<ExpenseEntity>> watchExpenses(String householdId) =>
      const Stream.empty();

  @override
  Stream<List<DebtEntity>> watchHouseholdDebts(String householdId) =>
      const Stream.empty();
}

void main() {
  late _FakeExpenseRepository repo;
  late SettleDebtUseCase useCase;

  DebtEntity buildDebt(DebtStatus status) => DebtEntity(
    id: 'tx1_u_dinda',
    transactionId: 'tx1',
    householdId: 'kos_1',
    fromUid: 'u_dinda',
    toUid: 'u_bima',
    amount: 45000,
    status: status,
    createdAt: DateTime(2026, 11, 17),
  );

  setUp(() {
    repo = _FakeExpenseRepository();
    useCase = SettleDebtUseCase(repository: repo);
  });

  group('SettleDebtUseCase — Alur 2 Langkah (P0-5 & DEC-007)', () {
    test('TC-SET-01: Debtor sah dapat menandai sudah bayar', () async {
      await useCase.markAsPaid(
        debt: buildDebt(DebtStatus.belumBayar),
        actorUid: 'u_dinda',
      );
      expect(repo.markPaidCalled, isTrue);
    });

    test('TC-SET-02: Creditor sah dapat mengonfirmasi pelunasan', () async {
      await useCase.confirmSettled(
        debt: buildDebt(DebtStatus.menungguKonfirmasi),
        actorUid: 'u_bima',
      );
      expect(repo.confirmSettledCalled, isTrue);
    });

    test(
      'TC-SET-NEG-01: Debtor dilarang mengonfirmasi pelunasannya sendiri',
      () {
        expect(
          () => useCase.confirmSettled(
            debt: buildDebt(DebtStatus.menungguKonfirmasi),
            actorUid: 'u_dinda',
          ),
          throwsA(isA<ValidationFailure>()),
        );
      },
    );

    test('TC-SET-NEG-02: Status lunas terkunci permanen (idempotensi)', () {
      expect(
        () => useCase.confirmSettled(
          debt: buildDebt(DebtStatus.lunas),
          actorUid: 'u_bima',
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('TC-SET-NEG-03: Creditor tidak bisa langsung melunaskan sebelum Langkah 1', () {
      expect(
        () => useCase.confirmSettled(
          debt: buildDebt(DebtStatus.belumBayar),
          actorUid: 'u_bima',
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });

  group('UserBalanceSummary — Saldo Reaktif (P0-6)', () {
    test('Saldo tidak berkurang pada Langkah 1, baru berkurang saat Lunas', () {
      final beforeConfirm = UserBalanceSummary.fromDebts(
        debts: [buildDebt(DebtStatus.menungguKonfirmasi)],
        userUid: 'u_dinda',
      );
      expect(beforeConfirm.totalOwed, 45000);
      expect(beforeConfirm.awaitingConfirmationCount, 1);

      final afterConfirm = UserBalanceSummary.fromDebts(
        debts: [buildDebt(DebtStatus.lunas)],
        userUid: 'u_dinda',
      );
      expect(afterConfirm.totalOwed, 0);
      expect(afterConfirm.activeUnpaidCount, 0);
    });
  });
}
