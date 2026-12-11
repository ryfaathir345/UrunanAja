import 'household_member_entity.dart';

class HouseholdEntity {
  final String id;
  final String name;
  final String inviteCode;
  final String createdBy;
  final DateTime createdAt;
  final List<HouseholdMemberEntity> members;
  final List<String> choreTasks;

  const HouseholdEntity({
    required this.id,
    required this.name,
    required this.inviteCode,
    required this.createdBy,
    required this.createdAt,
    this.members = const [],
    this.choreTasks = const [],
  });

  HouseholdMemberEntity? get coordinator {
    for (final member in members) {
      if (member.isCoordinator) return member;
    }
    return null;
  }

  bool isUserCoordinator(String uid) {
    final member = getMember(uid);
    return member?.isCoordinator ?? false;
  }

  HouseholdMemberEntity? getMember(String uid) {
    for (final member in members) {
      if (member.uid == uid) return member;
    }
    return null;
  }

  HouseholdEntity copyWith({
    String? id,
    String? name,
    String? inviteCode,
    String? createdBy,
    DateTime? createdAt,
    List<HouseholdMemberEntity>? members,
    List<String>? choreTasks,
  }) {
    return HouseholdEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      inviteCode: inviteCode ?? this.inviteCode,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      members: members ?? this.members,
      choreTasks: choreTasks ?? this.choreTasks,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HouseholdEntity &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          inviteCode == other.inviteCode &&
          createdBy == other.createdBy;

  @override
  int get hashCode =>
      id.hashCode ^ name.hashCode ^ inviteCode.hashCode ^ createdBy.hashCode;
}
