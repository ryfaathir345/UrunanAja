import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/features/household/domain/entities/household_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_member_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_role.dart';

void main() {
  group('HouseholdRole Unit Tests', () {
    test('fromString parses coordinator and koordinator correctly', () {
      expect(
        HouseholdRole.fromString('coordinator'),
        HouseholdRole.coordinator,
      );
      expect(
        HouseholdRole.fromString('COORDINATOR'),
        HouseholdRole.coordinator,
      );
      expect(
        HouseholdRole.fromString('koordinator'),
        HouseholdRole.coordinator,
      );
      expect(
        HouseholdRole.fromString('KOORDINATOR'),
        HouseholdRole.coordinator,
      );
    });

    test('fromString defaults to member for other inputs or null', () {
      expect(HouseholdRole.fromString('member'), HouseholdRole.member);
      expect(HouseholdRole.fromString('anggota'), HouseholdRole.member);
      expect(HouseholdRole.fromString(null), HouseholdRole.member);
      expect(HouseholdRole.fromString('unknown'), HouseholdRole.member);
    });

    test('displayName returns clear Indonesian roles', () {
      expect(HouseholdRole.coordinator.displayName, 'Koordinator & Bendahara');
      expect(HouseholdRole.member.displayName, 'Anggota');
    });

    test('value returns standard database string', () {
      expect(HouseholdRole.coordinator.value, 'coordinator');
      expect(HouseholdRole.member.value, 'member');
    });
  });

  group('HouseholdMemberEntity Unit Tests', () {
    final member = HouseholdMemberEntity(
      uid: 'uid_1',
      displayName: 'Bima Prasetyo',
      role: HouseholdRole.coordinator,
      joinOrder: 1,
      joinedAt: DateTime(2026, 11, 1),
    );

    test(
      'isCoordinator returns true for coordinator role and false for member',
      () {
        expect(member.isCoordinator, isTrue);

        final regularMember = HouseholdMemberEntity(
          uid: 'uid_2',
          displayName: 'Dinda Lestari',
          role: HouseholdRole.member,
          joinOrder: 2,
          joinedAt: DateTime(2026, 11, 2),
        );
        expect(regularMember.isCoordinator, isFalse);
      },
    );

    test('Equality and hashCode match for identical properties', () {
      final memberCopy = HouseholdMemberEntity(
        uid: 'uid_1',
        displayName: 'Bima Prasetyo',
        role: HouseholdRole.coordinator,
        joinOrder: 1,
        joinedAt: DateTime(2026, 11, 1),
      );
      expect(member, equals(memberCopy));
      expect(member.hashCode, equals(memberCopy.hashCode));
    });
  });

  group('HouseholdEntity Unit Tests', () {
    final coordinator = HouseholdMemberEntity(
      uid: 'bima_uid',
      displayName: 'Bima Prasetyo',
      role: HouseholdRole.coordinator,
      joinOrder: 1,
      joinedAt: DateTime(2026, 11, 1),
    );

    final member = HouseholdMemberEntity(
      uid: 'dinda_uid',
      displayName: 'Dinda Lestari',
      role: HouseholdRole.member,
      joinOrder: 2,
      joinedAt: DateTime(2026, 11, 2),
    );

    final household = HouseholdEntity(
      id: 'house_123',
      name: 'Kost Gracia 2',
      inviteCode: 'MLT8KQ',
      createdBy: 'bima_uid',
      createdAt: DateTime(2026, 11, 1),
      members: [coordinator, member],
    );

    test('coordinator getter finds coordinator member', () {
      expect(household.coordinator, isNotNull);
      expect(household.coordinator!.displayName, 'Bima Prasetyo');
      expect(household.coordinator!.isCoordinator, isTrue);
    });

    test('isUserCoordinator returns correct authorization boolean', () {
      expect(household.isUserCoordinator('bima_uid'), isTrue);
      expect(household.isUserCoordinator('dinda_uid'), isFalse);
      expect(household.isUserCoordinator('non_member_uid'), isFalse);
    });

    test('getMember finds member by UID or returns null', () {
      expect(household.getMember('dinda_uid'), equals(member));
      expect(household.getMember('stranger_uid'), isNull);
    });

    test('copyWith updates fields correctly', () {
      final updated = household.copyWith(name: 'Kost Gracia Baru');
      expect(updated.name, 'Kost Gracia Baru');
      expect(updated.id, household.id);
      expect(updated.inviteCode, household.inviteCode);
      expect(updated.members.length, 2);
    });
  });
}
