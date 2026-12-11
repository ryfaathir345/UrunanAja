import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/core/utils/currency_formatter.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_participant.dart';
import 'package:urunanaja/features/expenses/domain/usecases/calculate_split_usecase.dart';

void main() {
  const useCase = CalculateSplitUseCase();

  group('CalculateSplitUseCase — Equal Split (P0-3)', () {
    test('TC-EXP-01: Equal split 3 orang Rp 100.000, sisa ke pembayar', () {
      final result = useCase.calculateEqualSplit(
        amountTotal: 100000,
        payerUid: 'u_bima',
        members: const [
          (uid: 'u_bima', displayName: 'Bima'),
          (uid: 'u_dinda', displayName: 'Dinda'),
          (uid: 'u_rizky', displayName: 'Rizky'),
        ],
      );

      final bima = result.participants.firstWhere((p) => p.uid == 'u_bima');
      final dinda = result.participants.firstWhere((p) => p.uid == 'u_dinda');
      final rizky = result.participants.firstWhere((p) => p.uid == 'u_rizky');

      expect(bima.share, 33334);
      expect(dinda.share, 33333);
      expect(rizky.share, 33333);
      expect(result.debts.length, 2);
      expect(result.debts.every((d) => d.toUid == 'u_bima'), isTrue);
      expect(result.debts.any((d) => d.fromUid == 'u_bima'), isFalse);
    });

    test('TC-EXP-02: Equal split 4 orang Rp 100.000 rata Rp 25.000', () {
      final result = useCase.calculateEqualSplit(
        amountTotal: 100000,
        payerUid: 'u_bima',
        members: const [
          (uid: 'u_bima', displayName: 'Bima'),
          (uid: 'u_dinda', displayName: 'Dinda'),
          (uid: 'u_rizky', displayName: 'Rizky'),
          (uid: 'u_ayu', displayName: 'Ayu'),
        ],
      );

      expect(result.participants.every((p) => p.share == 25000), isTrue);
      expect(result.debts.length, 3);
    });

    test('TC-EXP-NEG-04/05: Nominal 0 atau negatif ditolak', () {
      expect(
        () => useCase.calculateEqualSplit(
          amountTotal: 0,
          payerUid: 'u_bima',
          members: const [
            (uid: 'u_bima', displayName: 'Bima'),
            (uid: 'u_dinda', displayName: 'Dinda'),
          ],
        ),
        throwsA(isA<ValidationFailure>()),
      );

      expect(
        () => useCase.calculateEqualSplit(
          amountTotal: -5000,
          payerUid: 'u_bima',
          members: const [
            (uid: 'u_bima', displayName: 'Bima'),
            (uid: 'u_dinda', displayName: 'Dinda'),
          ],
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('TC-EXP-NEG-01: Payer tidak tercantum di peserta ditolak', () {
      expect(
        () => useCase.calculateEqualSplit(
          amountTotal: 50000,
          payerUid: 'u_bima',
          members: const [
            (uid: 'u_dinda', displayName: 'Dinda'),
            (uid: 'u_rizky', displayName: 'Rizky'),
          ],
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });

  group('CalculateSplitUseCase — Custom Split (DEC-020 / OPN-019 Opsi A)', () {
    test(
      'TC-EXP-04: Pembayar boleh share Rp 0 dan tidak dibuatkan dokumen debt',
      () {
        final result = useCase.validateCustomSplit(
          amountTotal: 150000,
          payerUid: 'u_bima',
          participants: const [
            ExpenseParticipant(uid: 'u_bima', displayName: 'Bima', share: 0),
            ExpenseParticipant(
              uid: 'u_dinda',
              displayName: 'Dinda',
              share: 75000,
            ),
            ExpenseParticipant(
              uid: 'u_rizky',
              displayName: 'Rizky',
              share: 75000,
            ),
          ],
        );

        expect(result.participants.length, 3);
        expect(result.debts.length, 2);
        expect(result.debts.any((d) => d.fromUid == 'u_bima'), isFalse);
        expect(result.debts.every((d) => d.amount == 75000), isTrue);
      },
    );

    test('TC-DBT-NEG-02: Peserta lain share Rp 0 tidak menghasilkan debt', () {
      final result = useCase.validateCustomSplit(
        amountTotal: 100000,
        payerUid: 'u_bima',
        participants: const [
          ExpenseParticipant(uid: 'u_bima', displayName: 'Bima', share: 40000),
          ExpenseParticipant(
            uid: 'u_dinda',
            displayName: 'Dinda',
            share: 60000,
          ),
          ExpenseParticipant(uid: 'u_rizky', displayName: 'Rizky', share: 0),
        ],
      );

      expect(result.debts.length, 1);
      expect(result.debts.first.fromUid, 'u_dinda');
      expect(result.debts.first.amount, 60000);
    });

    test('TC-EXP-NEG-06/07: Share negatif atau total tidak cocok ditolak', () {
      expect(
        () => useCase.validateCustomSplit(
          amountTotal: 100000,
          payerUid: 'u_bima',
          participants: const [
            ExpenseParticipant(uid: 'u_bima', displayName: 'Bima', share: -10),
            ExpenseParticipant(
              uid: 'u_dinda',
              displayName: 'Dinda',
              share: 100010,
            ),
          ],
        ),
        throwsA(isA<ValidationFailure>()),
      );

      expect(
        () => useCase.validateCustomSplit(
          amountTotal: 100000,
          payerUid: 'u_bima',
          participants: const [
            ExpenseParticipant(
              uid: 'u_bima',
              displayName: 'Bima',
              share: 40000,
            ),
            ExpenseParticipant(
              uid: 'u_dinda',
              displayName: 'Dinda',
              share: 50000,
            ),
          ],
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });

  group('CurrencyFormatter', () {
    test('Format nominal penuh Rp 125.000 tanpa singkatan ambigu', () {
      expect(CurrencyFormatter.formatRupiah(0), 'Rp 0');
      expect(CurrencyFormatter.formatRupiah(45000), 'Rp 45.000');
      expect(CurrencyFormatter.formatRupiah(125000), 'Rp 125.000');
      expect(CurrencyFormatter.formatRupiah(1500000), 'Rp 1.500.000');
      expect(CurrencyFormatter.parseRupiah('Rp 125.000'), 125000);
    });
  });
}
