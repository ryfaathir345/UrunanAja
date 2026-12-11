enum HouseholdRole {
  coordinator,
  member;

  static HouseholdRole fromString(String? role) {
    if (role == null) return HouseholdRole.member;
    final normalized = role.toLowerCase().trim();
    if (normalized == 'coordinator' || normalized == 'koordinator') {
      return HouseholdRole.coordinator;
    }
    return HouseholdRole.member;
  }

  String get displayName {
    switch (this) {
      case HouseholdRole.coordinator:
        return 'Koordinator & Bendahara';
      case HouseholdRole.member:
        return 'Anggota';
    }
  }

  String get value =>
      this == HouseholdRole.coordinator ? 'coordinator' : 'member';
}
