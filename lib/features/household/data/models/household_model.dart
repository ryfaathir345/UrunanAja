import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/household_entity.dart';
import '../../domain/entities/household_member_entity.dart';

class HouseholdModel {
  static HouseholdEntity fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, {
    List<HouseholdMemberEntity> members = const [],
  }) {
    final data = snapshot.data() ?? {};
    final createdAtRaw = data['createdAt'];
    final DateTime createdAt;
    if (createdAtRaw is Timestamp) {
      createdAt = createdAtRaw.toDate();
    } else if (createdAtRaw is String) {
      createdAt = DateTime.tryParse(createdAtRaw) ?? DateTime.now();
    } else {
      createdAt = DateTime.now();
    }

    final rawChoreTasks = data['choreTasks'];
    final choreTasks = rawChoreTasks is List
        ? rawChoreTasks
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList()
        : const <String>[];

    return HouseholdEntity(
      id: snapshot.id,
      name: data['name'] as String? ?? '',
      inviteCode: data['inviteCode'] as String? ?? '',
      createdBy: data['createdBy'] as String? ?? '',
      createdAt: createdAt,
      members: members,
      choreTasks: choreTasks,
    );
  }

  static Map<String, dynamic> toFirestore(HouseholdEntity entity) {
    return {
      'name': entity.name,
      'inviteCode': entity.inviteCode,
      'createdBy': entity.createdBy,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
