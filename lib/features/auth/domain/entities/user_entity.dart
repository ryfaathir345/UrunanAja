enum HouseholdStatus { unknown, noHousehold, hasHousehold }

class UserEntity {
  final String id;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final bool emailVerified;
  final HouseholdStatus householdStatus;
  final String? householdId;

  const UserEntity({
    required this.id,
    required this.email,
    this.displayName,
    this.photoUrl,
    this.emailVerified = true,
    this.householdStatus = HouseholdStatus.unknown,
    this.householdId,
  });

  /// Helper getter untuk kompatibilitas pengecekan boolean
  bool get hasHousehold => householdStatus == HouseholdStatus.hasHousehold;

  UserEntity copyWith({
    String? id,
    String? email,
    String? displayName,
    String? photoUrl,
    bool? emailVerified,
    HouseholdStatus? householdStatus,
    String? householdId,
  }) {
    return UserEntity(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      emailVerified: emailVerified ?? this.emailVerified,
      householdStatus: householdStatus ?? this.householdStatus,
      householdId: householdId ?? this.householdId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserEntity &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          email == other.email &&
          displayName == other.displayName &&
          photoUrl == other.photoUrl &&
          emailVerified == other.emailVerified &&
          householdStatus == other.householdStatus &&
          householdId == other.householdId;

  @override
  int get hashCode =>
      id.hashCode ^
      email.hashCode ^
      displayName.hashCode ^
      photoUrl.hashCode ^
      emailVerified.hashCode ^
      householdStatus.hashCode ^
      householdId.hashCode;
}
