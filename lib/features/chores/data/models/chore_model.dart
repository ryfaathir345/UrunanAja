import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/chore_entity.dart';

class ChoreModel extends ChoreEntity {
  const ChoreModel({
    required super.id,
    required super.householdId,
    required super.weekKey,
    required super.weekStart,
    required super.slotIndex,
    required super.task,
    required super.assigneeUid,
    required super.assigneeName,
    required super.status,
    super.doneAt,
    super.doneByUid,
    super.isFromCache = false,
    super.hasPendingWrites = false,
  });

  factory ChoreModel.fromEntity(ChoreEntity entity) {
    return ChoreModel(
      id: entity.id,
      householdId: entity.householdId,
      weekKey: entity.weekKey,
      weekStart: entity.weekStart,
      slotIndex: entity.slotIndex,
      task: entity.task,
      assigneeUid: entity.assigneeUid,
      assigneeName: entity.assigneeName,
      status: entity.status,
      doneAt: entity.doneAt,
      doneByUid: entity.doneByUid,
    );
  }

  factory ChoreModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    bool? isFromCache,
  }) {
    final data = doc.data() ?? {};
    final rawSlot = data['slotIndex'];

    return ChoreModel(
      id: data['id'] as String? ?? doc.id,
      householdId: data['householdId'] as String? ?? '',
      weekKey: data['weekKey'] as String? ?? '',
      weekStart: (data['weekStart'] as Timestamp?)?.toDate() ?? DateTime.now(),
      slotIndex: rawSlot is int ? rawSlot : (rawSlot as num?)?.toInt() ?? 0,
      task: data['task'] as String? ?? '',
      assigneeUid: data['assigneeUid'] as String? ?? '',
      assigneeName: data['assigneeName'] as String? ?? 'Anggota',
      status: ChoreStatus.fromValue(data['status'] as String? ?? 'belum'),
      doneAt: (data['doneAt'] as Timestamp?)?.toDate(),
      doneByUid: data['doneByUid'] as String?,
      isFromCache: isFromCache ?? doc.metadata.isFromCache,
      hasPendingWrites: doc.metadata.hasPendingWrites,
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'id': id,
      'householdId': householdId,
      'weekKey': weekKey,
      'weekStart': Timestamp.fromDate(weekStart),
      'slotIndex': slotIndex,
      'task': task,
      'assigneeUid': assigneeUid,
      'assigneeName': assigneeName,
      'status': ChoreStatus.belum.value,
      'doneAt': null,
      'doneByUid': null,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
