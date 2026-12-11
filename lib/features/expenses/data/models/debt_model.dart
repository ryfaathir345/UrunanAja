import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/debt_entity.dart';

class DebtModel extends DebtEntity {
  const DebtModel({
    required super.id,
    required super.transactionId,
    required super.householdId,
    required super.fromUid,
    required super.toUid,
    required super.amount,
    required super.status,
    super.paidMarkedAt,
    super.confirmedAt,
    required super.createdAt,
    super.updatedAt,
    super.isFromCache = false,
    super.hasPendingWrites = false,
  });

  factory DebtModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    bool? isFromCache,
  }) {
    final data = doc.data() ?? {};
    final rawAmount = data['amount'];

    return DebtModel(
      id: data['id'] as String? ?? doc.id,
      transactionId: data['transactionId'] as String? ?? '',
      householdId: data['householdId'] as String? ?? '',
      fromUid: data['fromUid'] as String? ?? '',
      toUid: data['toUid'] as String? ?? '',
      amount: rawAmount is int ? rawAmount : (rawAmount as num?)?.toInt() ?? 0,
      status: DebtStatus.fromValue(data['status'] as String? ?? 'belum_bayar'),
      paidMarkedAt: (data['paidMarkedAt'] as Timestamp?)?.toDate(),
      confirmedAt: (data['confirmedAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      isFromCache: isFromCache ?? doc.metadata.isFromCache,
      hasPendingWrites: doc.metadata.hasPendingWrites,
    );
  }

  Map<String, dynamic> toFirestoreCreateMap() {
    return {
      'id': id,
      'transactionId': transactionId,
      'householdId': householdId,
      'fromUid': fromUid,
      'toUid': toUid,
      'amount': amount,
      'status': DebtStatus.belumBayar.value,
      'paidMarkedAt': null,
      'confirmedAt': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': null,
    };
  }
}
