import 'dart:typed_data';

import '../../../../core/errors/failures.dart';
import '../entities/expense_category.dart';
import '../entities/expense_entity.dart';
import '../entities/expense_participant.dart';
import '../entities/split_mode.dart';
import '../repositories/expense_repository.dart';
import 'calculate_split_usecase.dart';

class CreateExpenseUseCase {
  final ExpenseRepository repository;
  final CalculateSplitUseCase calculateSplit;

  const CreateExpenseUseCase({
    required this.repository,
    this.calculateSplit = const CalculateSplitUseCase(),
  });

  Future<ExpenseEntity> call({
    required String householdId,
    required String title,
    required int amountTotal,
    required ExpenseCategory category,
    String? storeName,
    required String payerUid,
    required String createdBy,
    required SplitMode splitMode,
    required List<ExpenseParticipant> participants,
    Uint8List? compressedReceiptBytes,
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      throw const ValidationFailure('Keperluan pengeluaran wajib diisi');
    }

    final trimmedStore = storeName?.trim();
    if (trimmedStore != null && trimmedStore.length > 60) {
      throw const ValidationFailure('Nama toko maksimal 60 karakter');
    }

    if (compressedReceiptBytes != null &&
        compressedReceiptBytes.lengthInBytes > 512000) {
      throw const ValidationFailure(
        'Ukuran foto struk tidak boleh melebihi 500 KB',
      );
    }

    final validated = splitMode == SplitMode.equal
        ? calculateSplit.calculateEqualSplit(
            amountTotal: amountTotal,
            payerUid: payerUid,
            members: participants
                .map((p) => (uid: p.uid, displayName: p.displayName))
                .toList(),
          )
        : calculateSplit.validateCustomSplit(
            amountTotal: amountTotal,
            payerUid: payerUid,
            participants: participants,
          );

    return repository.createExpense(
      CreateExpenseParams(
        householdId: householdId,
        title: trimmedTitle,
        amountTotal: amountTotal,
        category: category,
        storeName: (trimmedStore == null || trimmedStore.isEmpty)
            ? null
            : trimmedStore,
        payerUid: payerUid,
        createdBy: createdBy,
        splitMode: splitMode,
        participants: validated.participants,
        compressedReceiptBytes: compressedReceiptBytes,
      ),
    );
  }
}
