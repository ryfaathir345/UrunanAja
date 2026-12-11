import 'household_role.dart';

class HouseholdMemberEntity {
  final String uid;
  final String displayName;
  final HouseholdRole role;
  final int joinOrder;
  final DateTime joinedAt;
  final String? phone;

  const HouseholdMemberEntity({
    required this.uid,
    required this.displayName,
    required this.role,
    required this.joinOrder,
    required this.joinedAt,
    this.phone,
  });

  bool get isCoordinator => role == HouseholdRole.coordinator;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HouseholdMemberEntity &&
          runtimeType == other.runtimeType &&
          uid == other.uid &&
          displayName == other.displayName &&
          role == other.role &&
          joinOrder == other.joinOrder &&
          phone == other.phone;

  @override
  int get hashCode =>
      uid.hashCode ^
      displayName.hashCode ^
      role.hashCode ^
      joinOrder.hashCode ^
      phone.hashCode;
}
