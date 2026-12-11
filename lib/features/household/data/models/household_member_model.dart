import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/household_member_entity.dart';
import '../../domain/entities/household_role.dart';

class HouseholdMemberModel {
  static HouseholdMemberEntity fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};
    final joinedAtRaw = data['joinedAt'];
    final DateTime joinedAt;
    if (joinedAtRaw is Timestamp) {
      joinedAt = joinedAtRaw.toDate();
    } else if (joinedAtRaw is String) {
      joinedAt = DateTime.tryParse(joinedAtRaw) ?? DateTime.now();
    } else {
      joinedAt = DateTime.now();
    }

    return HouseholdMemberEntity(
      uid: data['uid'] as String? ?? snapshot.id,
      displayName: data['displayName'] as String? ?? 'Anggota',
      role: HouseholdRole.fromString(data['role'] as String?),
      joinOrder: (data['joinOrder'] as num?)?.toInt() ?? 1,
      joinedAt: joinedAt,
      phone: data['phone'] as String?,
    );
  }

  static Map<String, dynamic> toFirestore(HouseholdMemberEntity entity) {
    return {
      'uid': entity.uid,
      'displayName': entity.displayName,
      'role': entity.role.value,
      'joinOrder': entity.joinOrder,
      'joinedAt': FieldValue.serverTimestamp(),
    };
  }
}
