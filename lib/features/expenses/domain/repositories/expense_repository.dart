import 'dart:typed_data';

import '../entities/debt_entity.dart';
import '../entities/expense_category.dart';
import '../entities/expense_entity.dart';
import '../entities/expense_participant.dart';
import '../entities/split_mode.dart';

class CreateExpenseParams {
  final String householdId;
  final String title;
  final int amountTotal;
  final ExpenseCategory category;
  final String? storeName;
  final String payerUid;
  final String createdBy;
  final SplitMode splitMode;
  final List<ExpenseParticipant> participants;
  final Uint8List? compressedReceiptBytes;

  const CreateExpenseParams({
    required this.householdId,
    required this.title,
    required this.amountTotal,
    required this.category,
    this.storeName,
    required this.payerUid,
    required this.createdBy,
    required this.splitMode,
    required this.participants,
    this.compressedReceiptBytes,
  });
}

abstract class ExpenseRepository {
  /// Menyimpan transaksi dan dokumen utang anak secara atomik (`WriteBatch`, DEC-019).
  /// Jika [params.compressedReceiptBytes] disertakan, unggah ke Storage sebelum commit
  /// dan lakukan best-effort cleanup apabila batch Firestore gagal.
  Future<ExpenseEntity> createExpense(CreateExpenseParams params);

  /// Stream daftar transaksi pada rumah tertentu, diurutkan terbaru ke terlama.
  Stream<List<ExpenseEntity>> watchExpenses(String householdId);

  /// Stream satu transaksi berdasarkan ID.
  Stream<ExpenseEntity?> watchExpenseById({
    required String householdId,
    required String transactionId,
  });

  /// Stream seluruh dokumen utang pada rumah tertentu.
  Stream<List<DebtEntity>> watchHouseholdDebts(String householdId);

  /// Stream dokumen utang untuk satu transaksi tertentu.
  Stream<List<DebtEntity>> watchDebtsForTransaction({
    required String householdId,
    required String transactionId,
  });

  /// Langkah 1 pelunasan (DEC-007): Debtor (`fromUid`) menandai "Saya Sudah Bayar".
  Future<void> markDebtAsPaid({
    required String householdId,
    required String debtId,
    required String actorUid,
  });

  /// Langkah 2 pelunasan (DEC-007): Creditor (`toUid`) mengonfirmasi "Konfirmasi Diterima".
  Future<void> confirmDebtSettled({
    required String householdId,
    required String debtId,
    required String actorUid,
  });

  /// Mendapatkan download URL foto struk dari Firebase Storage.
  Future<String?> getReceiptDownloadUrl({
    required String householdId,
    required String transactionId,
  });
}
