import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/services/firebase/firebase_storage_service.dart';
import '../../../../core/services/firebase/firestore_service.dart';
import '../../domain/entities/debt_entity.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/repositories/expense_repository.dart';
import '../models/debt_model.dart';
import '../models/expense_model.dart';

abstract class ExpenseRemoteDataSource {
  Future<ExpenseEntity> createExpense(CreateExpenseParams params);
  Stream<List<ExpenseEntity>> watchExpenses(String householdId);
  Stream<ExpenseEntity?> watchExpenseById({
    required String householdId,
    required String transactionId,
  });
  Stream<List<DebtEntity>> watchHouseholdDebts(String householdId);
  Stream<List<DebtEntity>> watchDebtsForTransaction({
    required String householdId,
    required String transactionId,
  });
  Future<void> markDebtAsPaid({
    required String householdId,
    required String debtId,
  });
  Future<void> confirmDebtSettled({
    required String householdId,
    required String debtId,
  });
  Future<String?> getReceiptDownloadUrl({
    required String householdId,
    required String transactionId,
  });
}

class ExpenseRemoteDataSourceImpl implements ExpenseRemoteDataSource {
  final FirestoreService firestoreService;
  final FirebaseStorageService storageService;

  ExpenseRemoteDataSourceImpl({
    required this.firestoreService,
    required this.storageService,
  });

  @override
  Future<ExpenseEntity> createExpense(CreateExpenseParams params) async {
    final txRef = firestoreService
        .transactionsCollection(params.householdId)
        .doc();
    final txId = txRef.id;
    String? uploadedReceiptPath;

    if (params.compressedReceiptBytes != null) {
      try {
        await storageService.uploadReceiptBytes(
          householdId: params.householdId,
          transactionId: txId,
          bytes: params.compressedReceiptBytes!,
          uploadedBy: params.createdBy,
        );
        uploadedReceiptPath =
            'households/${params.householdId}/receipts/$txId.jpg';
      } catch (e) {
        throw ServerException('Gagal mengunggah foto struk: $e');
      }
    }

    final now = DateTime.now();
    final expenseModel = ExpenseModel(
      id: txId,
      householdId: params.householdId,
      title: params.title,
      amountTotal: params.amountTotal,
      category: params.category,
      storeName: params.storeName,
      payerUid: params.payerUid,
      splitMode: params.splitMode,
      participants: params.participants,
      participantUids: params.participants.map((p) => p.uid).toList(),
      receiptPath: uploadedReceiptPath,
      createdBy: params.createdBy,
      createdAt: now,
    );

    final batch = firestoreService.firestore.batch();
    batch.set(txRef, expenseModel.toFirestoreCreateMap());

    for (final participant in params.participants) {
      // DEC-020: no self-debt & peserta dengan share Rp 0 tidak menghasilkan debt
      if (participant.uid == params.payerUid || participant.share <= 0) {
        continue;
      }
      final debtId = DebtEntity.buildDeterministicId(
        transactionId: txId,
        fromUid: participant.uid,
      );
      final debtRef = firestoreService
          .debtsCollection(params.householdId)
          .doc(debtId);
      final debtModel = DebtModel(
        id: debtId,
        transactionId: txId,
        householdId: params.householdId,
        fromUid: participant.uid,
        toUid: params.payerUid,
        amount: participant.share,
        status: DebtStatus.belumBayar,
        createdAt: now,
      );
      batch.set(debtRef, debtModel.toFirestoreCreateMap());
    }

    try {
      await batch.commit();
      return expenseModel;
    } on FirebaseException catch (e) {
      await _cleanupOrphanReceipt(
        householdId: params.householdId,
        transactionId: txId,
        hasUploadedReceipt: uploadedReceiptPath != null,
      );
      throw ServerException(_mapFirestoreError(e));
    } catch (e) {
      await _cleanupOrphanReceipt(
        householdId: params.householdId,
        transactionId: txId,
        hasUploadedReceipt: uploadedReceiptPath != null,
      );
      throw ServerException('Gagal menyimpan pengeluaran: $e');
    }
  }

  Future<void> _cleanupOrphanReceipt({
    required String householdId,
    required String transactionId,
    required bool hasUploadedReceipt,
  }) async {
    if (!hasUploadedReceipt) return;
    try {
      await storageService.deleteReceipt(
        householdId: householdId,
        transactionId: transactionId,
      );
    } catch (_) {
      // Best-effort cleanup sesuai spesifikasi Task 3.3-P7-R
    }
  }

  @override
  Stream<List<ExpenseEntity>> watchExpenses(String householdId) {
    return firestoreService
        .transactionsCollection(householdId)
        .orderBy('createdAt', descending: true)
        .snapshots(includeMetadataChanges: true)
        .map(
          (snap) => snap.docs
              .map(
                (doc) => ExpenseModel.fromFirestore(
                  doc,
                  isFromCache: snap.metadata.isFromCache,
                ),
              )
              .toList(),
        );
  }

  @override
  Stream<ExpenseEntity?> watchExpenseById({
    required String householdId,
    required String transactionId,
  }) {
    return firestoreService
        .transactionsCollection(householdId)
        .doc(transactionId)
        .snapshots(includeMetadataChanges: true)
        .map((doc) => doc.exists ? ExpenseModel.fromFirestore(doc) : null);
  }

  @override
  Stream<List<DebtEntity>> watchHouseholdDebts(String householdId) {
    return firestoreService
        .debtsCollection(householdId)
        .snapshots(includeMetadataChanges: true)
        .map(
          (snap) => snap.docs
              .map(
                (doc) => DebtModel.fromFirestore(
                  doc,
                  isFromCache: snap.metadata.isFromCache,
                ),
              )
              .toList(),
        );
  }

  @override
  Stream<List<DebtEntity>> watchDebtsForTransaction({
    required String householdId,
    required String transactionId,
  }) {
    return firestoreService
        .debtsCollection(householdId)
        .where('transactionId', isEqualTo: transactionId)
        .snapshots(includeMetadataChanges: true)
        .map(
          (snap) => snap.docs
              .map(
                (doc) => DebtModel.fromFirestore(
                  doc,
                  isFromCache: snap.metadata.isFromCache,
                ),
              )
              .toList(),
        );
  }

  @override
  Future<void> markDebtAsPaid({
    required String householdId,
    required String debtId,
  }) async {
    try {
      await firestoreService.debtsCollection(householdId).doc(debtId).update({
        'status': DebtStatus.menungguKonfirmasi.value,
        'paidMarkedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw ServerException(_mapFirestoreError(e));
    }
  }

  @override
  Future<void> confirmDebtSettled({
    required String householdId,
    required String debtId,
  }) async {
    try {
      await firestoreService.debtsCollection(householdId).doc(debtId).update({
        'status': DebtStatus.lunas.value,
        'confirmedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw ServerException(_mapFirestoreError(e));
    }
  }

  @override
  Future<String?> getReceiptDownloadUrl({
    required String householdId,
    required String transactionId,
  }) async {
    try {
      return await storageService.getReceiptDownloadUrl(
        householdId: householdId,
        transactionId: transactionId,
      );
    } catch (_) {
      return null;
    }
  }

  String _mapFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Anda tidak memiliki izin untuk melakukan tindakan ini.';
      case 'unavailable':
        return 'Koneksi jaringan tidak tersedia. Coba lagi saat online.';
      case 'not-found':
        return 'Data transaksi atau tagihan tidak ditemukan.';
      default:
        return e.message ?? 'Terjadi kesalahan pada database.';
    }
  }
}
