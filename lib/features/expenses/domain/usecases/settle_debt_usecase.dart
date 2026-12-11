import '../../../../core/errors/failures.dart';
import '../entities/debt_entity.dart';
import '../repositories/expense_repository.dart';

/// Use case pelunasan 2 langkah sesuai PRD P0-5 & DEC-007:
/// - Langkah 1: Debtor (`fromUid`) menandai "Saya Sudah Bayar" (`belum_bayar` -> `menunggu_konfirmasi`).
/// - Langkah 2: Creditor (`toUid`) mengonfirmasi "Konfirmasi Diterima" (`menunggu_konfirmasi` -> `lunas`).
/// - Anti self-confirmation & status `lunas` bersifat immutable permanen.
class SettleDebtUseCase {
  final ExpenseRepository repository;

  const SettleDebtUseCase({required this.repository});

  Future<void> markAsPaid({
    required DebtEntity debt,
    required String actorUid,
  }) async {
    if (debt.isSettled) {
      throw const ValidationFailure('Tagihan ini sudah berstatus Lunas');
    }
    if (!debt.isUnpaid) {
      throw const ValidationFailure(
        'Tagihan sudah ditandai bayar dan menunggu konfirmasi penerima',
      );
    }
    if (actorUid != debt.fromUid) {
      throw const ValidationFailure(
        'Hanya anggota yang berutang yang dapat menandai sudah bayar',
      );
    }

    await repository.markDebtAsPaid(
      householdId: debt.householdId,
      debtId: debt.id,
      actorUid: actorUid,
    );
  }

  Future<void> confirmSettled({
    required DebtEntity debt,
    required String actorUid,
  }) async {
    if (debt.isSettled) {
      throw const ValidationFailure('Tagihan ini sudah dikonfirmasi Lunas');
    }
    if (!debt.isAwaitingConfirmation) {
      throw const ValidationFailure(
        'Tagihan belum ditandai sudah bayar oleh pihak berutang',
      );
    }
    if (actorUid == debt.fromUid) {
      throw const ValidationFailure(
        'Pihak berutang tidak dapat mengonfirmasi pelunasannya sendiri',
      );
    }
    if (actorUid != debt.toUid) {
      throw const ValidationFailure(
        'Hanya penerima pembayaran yang dapat mengonfirmasi pelunasan',
      );
    }

    await repository.confirmDebtSettled(
      householdId: debt.householdId,
      debtId: debt.id,
      actorUid: actorUid,
    );
  }
}
