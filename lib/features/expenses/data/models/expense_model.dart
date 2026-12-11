import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/entities/split_mode.dart';
import 'expense_participant_model.dart';

class ExpenseModel extends ExpenseEntity {
  const ExpenseModel({
    required super.id,
    required super.householdId,
    required super.title,
    required super.amountTotal,
    required super.category,
    super.storeName,
    required super.payerUid,
    required super.splitMode,
    required super.participants,
    required super.participantUids,
    super.receiptPath,
    required super.createdBy,
    required super.createdAt,
    super.isFromCache = false,
    super.hasPendingWrites = false,
  });

  factory ExpenseModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    bool? isFromCache,
  }) {
    final data = doc.data() ?? {};
    final rawAmount = data['amountTotal'];
    final rawParticipants = (data['participants'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(ExpenseParticipantModel.fromMap)
        .toList();

    final rawParticipantUids = (data['participantUids'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();

    final createdAtTimestamp = data['createdAt'] as Timestamp?;

    return ExpenseModel(
      id: data['id'] as String? ?? doc.id,
      householdId: data['householdId'] as String? ?? '',
      title:
          data['title'] as String? ??
          data['storeName'] as String? ??
          'Pengeluaran Bersama',
      amountTotal: rawAmount is int
          ? rawAmount
          : (rawAmount as num?)?.toInt() ?? 0,
      category: ExpenseCategory.fromLabel(
        data['category'] as String? ?? 'Lainnya',
      ),
      storeName: data['storeName'] as String?,
      payerUid: data['payerUid'] as String? ?? '',
      splitMode: SplitMode.fromValue(data['splitMode'] as String? ?? 'equal'),
      participants: rawParticipants,
      participantUids: rawParticipantUids,
      receiptPath: data['receiptPath'] as String?,
      createdBy: data['createdBy'] as String? ?? '',
      createdAt: createdAtTimestamp?.toDate() ?? DateTime.now(),
      isFromCache: isFromCache ?? doc.metadata.isFromCache,
      hasPendingWrites: doc.metadata.hasPendingWrites,
    );
  }

  Map<String, dynamic> toFirestoreCreateMap() {
    return {
      'id': id,
      'householdId': householdId,
      'title': title,
      'amountTotal': amountTotal,
      'category': category.label,
      'storeName': storeName,
      'payerUid': payerUid,
      'splitMode': splitMode.value,
      'participants': participants
          .map((p) => ExpenseParticipantModel.fromEntity(p).toMap())
          .toList(),
      'participantUids': participantUids,
      'receiptPath': receiptPath,
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': null,
    };
  }
}
