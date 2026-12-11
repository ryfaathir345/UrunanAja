import '../../../../core/errors/failures.dart';
import '../entities/debt_entity.dart';
import '../entities/expense_participant.dart';
import '../entities/split_mode.dart';

class SplitCalculationResult {
  final List<ExpenseParticipant> participants;
  final List<DebtDraft> debts;

  const SplitCalculationResult({
    required this.participants,
    required this.debts,
  });
}

class DebtDraft {
  final String fromUid;
  final String toUid;
  final int amount;

  const DebtDraft({
    required this.fromUid,
    required this.toUid,
    required this.amount,
  });

  String buildId(String transactionId) => DebtEntity.buildDeterministicId(
    transactionId: transactionId,
    fromUid: fromUid,
  );
}

/// Use case domain murni untuk menghitung & memvalidasi pembagian tagihan
/// sesuai PRD P0-3 dan DEC-020 (Resolusi OPN-019 Opsi A).
class CalculateSplitUseCase {
  const CalculateSplitUseCase();

  /// Menghitung pembagian rata (equal split):
  /// - Pembayar utama wajib ikut serta dalam daftar peserta.
  /// - Sisa pembulatan integer dibebankan ke pembayar utama.
  SplitCalculationResult calculateEqualSplit({
    required int amountTotal,
    required String payerUid,
    required List<({String uid, String displayName})> members,
  }) {
    if (amountTotal <= 0) {
      throw const ValidationFailure('Nominal harus lebih dari Rp 0');
    }
    if (members.isEmpty) {
      throw const ValidationFailure('Minimal satu peserta harus dipilih');
    }

    final uniqueUids = members.map((m) => m.uid).toSet();
    if (uniqueUids.length != members.length) {
      throw const ValidationFailure('Daftar peserta mengandung UID ganda');
    }

    if (!uniqueUids.contains(payerUid)) {
      throw const ValidationFailure(
        'Pembayar utama wajib tercantum dalam daftar peserta',
      );
    }

    final count = members.length;
    final baseShare = amountTotal ~/ count;
    final remainder = amountTotal - (baseShare * count);

    final participants = members.map((member) {
      final share = member.uid == payerUid ? baseShare + remainder : baseShare;
      return ExpenseParticipant(
        uid: member.uid,
        displayName: member.displayName,
        share: share,
      );
    }).toList();

    return _validateAndBuildDebts(
      amountTotal: amountTotal,
      payerUid: payerUid,
      splitMode: SplitMode.equal,
      participants: participants,
    );
  }

  /// Memvalidasi pembagian kustom (custom split / pilih anggota) sesuai DEC-020:
  /// - Pembayar utama wajib tercantum dalam `participants` dan boleh memiliki share Rp 0.
  /// - Total seluruh share wajib tepat sama dengan `amountTotal`.
  /// - Peserta dengan share Rp 0 tidak menghasilkan dokumen debt.
  /// - Tidak ada self-debt (`fromUid != toUid`).
  SplitCalculationResult validateCustomSplit({
    required int amountTotal,
    required String payerUid,
    required List<ExpenseParticipant> participants,
  }) {
    return _validateAndBuildDebts(
      amountTotal: amountTotal,
      payerUid: payerUid,
      splitMode: SplitMode.custom,
      participants: participants,
    );
  }

  SplitCalculationResult _validateAndBuildDebts({
    required int amountTotal,
    required String payerUid,
    required SplitMode splitMode,
    required List<ExpenseParticipant> participants,
  }) {
    if (amountTotal <= 0) {
      throw const ValidationFailure('Nominal harus lebih dari Rp 0');
    }
    if (participants.isEmpty) {
      throw const ValidationFailure('Minimal satu peserta harus dipilih');
    }

    final uids = <String>{};
    var sumShare = 0;
    var hasPayer = false;

    for (final p in participants) {
      if (!uids.add(p.uid)) {
        throw const ValidationFailure('Daftar peserta mengandung UID ganda');
      }
      if (p.share < 0) {
        throw const ValidationFailure('Bagian peserta tidak boleh negatif');
      }
      if (p.uid == payerUid) {
        hasPayer = true;
        if (splitMode == SplitMode.equal && p.share <= 0) {
          throw const ValidationFailure(
            'Pada mode bagi rata, pembayar utama wajib ikut menanggung tagihan',
          );
        }
      }
      sumShare += p.share;
    }

    if (!hasPayer) {
      throw const ValidationFailure(
        'Pembayar utama wajib tercantum dalam daftar peserta',
      );
    }

    if (sumShare != amountTotal) {
      throw const ValidationFailure(
        'Total pembagian harus sama dengan total transaksi',
      );
    }

    final debts = <DebtDraft>[];
    for (final p in participants) {
      // DEC-020: no self-debt dan tidak membuat dokumen debt untuk share Rp 0
      if (p.uid == payerUid || p.share <= 0) {
        continue;
      }
      debts.add(DebtDraft(fromUid: p.uid, toUid: payerUid, amount: p.share));
    }

    if (debts.isEmpty) {
      throw const ValidationFailure(
        'Minimal satu anggota selain pembayar harus memiliki bagian lebih dari Rp 0',
      );
    }

    return SplitCalculationResult(participants: participants, debts: debts);
  }
}
