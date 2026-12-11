import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/errors/exceptions.dart';
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/features/household/data/datasources/household_remote_data_source.dart';
import 'package:urunanaja/features/household/data/repositories/household_repository_impl.dart';
import 'package:urunanaja/features/household/domain/entities/household_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_member_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_role.dart';

class FakeHouseholdRemoteDataSource implements HouseholdRemoteDataSource {
  HouseholdEntity? mockHousehold;
  List<HouseholdMemberEntity> mockMembers = [];
  String? mockUserHouseholdId;

  bool throwErrorOnCreate = false;
  bool throwErrorOnJoin = false;
  String errorMessage = 'Error occurred';

  @override
  Future<HouseholdEntity> createHousehold({
    required String name,
    required String userDisplayName,
  }) async {
    if (throwErrorOnCreate) {
      throw ServerException(errorMessage);
    }
    final creator = HouseholdMemberEntity(
      uid: 'user_bima',
      displayName: userDisplayName,
      role: HouseholdRole.coordinator,
      joinOrder: 1,
      joinedAt: DateTime(2026, 11, 1),
    );
    final household = HouseholdEntity(
      id: 'house_abc',
      name: name,
      inviteCode: 'MLT8KQ',
      createdBy: 'user_bima',
      createdAt: DateTime(2026, 11, 1),
      members: [creator],
    );
    mockHousehold = household;
    mockMembers = [creator];
    mockUserHouseholdId = 'house_abc';
    return household;
  }

  @override
  Future<HouseholdEntity> joinHousehold({
    required String inviteCode,
    required String userDisplayName,
  }) async {
    if (throwErrorOnJoin) {
      throw ServerException(errorMessage);
    }
    final newMember = HouseholdMemberEntity(
      uid: 'user_dinda',
      displayName: userDisplayName,
      role: HouseholdRole.member,
      joinOrder: mockMembers.length + 1,
      joinedAt: DateTime(2026, 11, 2),
    );
    mockMembers.add(newMember);
    final updated = mockHousehold!.copyWith(members: List.of(mockMembers));
    mockHousehold = updated;
    mockUserHouseholdId = updated.id;
    return updated;
  }

  @override
  Future<HouseholdEntity?> getHousehold(String householdId) async {
    if (mockHousehold?.id == householdId) {
      return mockHousehold?.copyWith(members: mockMembers);
    }
    return null;
  }

  @override
  Stream<HouseholdEntity?> watchHousehold(String householdId) {
    return Stream.value(mockHousehold?.copyWith(members: mockMembers));
  }

  @override
  Future<List<HouseholdMemberEntity>> getMembers(String householdId) async {
    return mockMembers;
  }

  @override
  Stream<List<HouseholdMemberEntity>> watchMembers(String householdId) {
    return Stream.value(mockMembers);
  }

  @override
  Future<String?> getUserHouseholdId(String uid) async {
    return mockUserHouseholdId;
  }

  @override
  Stream<String?> watchUserHouseholdId(String uid) {
    return Stream.value(mockUserHouseholdId);
  }

  @override
  Future<void> updateMemberPhone({
    required String householdId,
    required String uid,
    required String phone,
  }) async {}
}

void main() {
  late FakeHouseholdRemoteDataSource dataSource;
  late HouseholdRepositoryImpl repository;

  setUp(() {
    dataSource = FakeHouseholdRemoteDataSource();
    repository = HouseholdRepositoryImpl(remoteDataSource: dataSource);
  });

  group('HouseholdRepository Unit Tests', () {
    test('1. createHousehold berhasil mengembalikan HouseholdEntity dan role coordinator', () async {
      final household = await repository.createHousehold(
        name: 'Kontrakan Melati',
        userDisplayName: 'Bima Prasetyo',
      );

      expect(household.name, 'Kontrakan Melati');
      expect(household.inviteCode.length, 6);
      expect(household.members.length, 1);
      expect(household.members.first.isCoordinator, isTrue);
      expect(household.members.first.displayName, 'Bima Prasetyo');
    });

    test('2. createHousehold gagal saat nama tidak valid -> melempar ValidationFailure', () async {
      dataSource.throwErrorOnCreate = true;
      dataSource.errorMessage =
          'Nama rumah harus memiliki 3 hingga 40 karakter';

      expect(
        () => repository.createHousehold(name: 'AB', userDisplayName: 'Bima'),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            contains('Nama rumah harus memiliki 3 hingga 40 karakter'),
          ),
        ),
      );
    });

    test(
      '3. joinHousehold berhasil menambahkan anggota dengan role member',
      () async {
        // Inisialisasi rumah terlebih dahulu
        await repository.createHousehold(
          name: 'Kontrakan Melati',
          userDisplayName: 'Bima',
        );

        // Anggota kedua bergabung
        final updatedHousehold = await repository.joinHousehold(
          inviteCode: 'MLT8KQ',
          userDisplayName: 'Dinda Lestari',
        );

        expect(updatedHousehold.members.length, 2);
        final newMember = updatedHousehold.getMember('user_dinda');
        expect(newMember, isNotNull);
        expect(newMember!.role, HouseholdRole.member);
        expect(newMember.joinOrder, 2);
      },
    );

    test('4. joinHousehold gagal saat kode tidak ditemukan -> melempar ValidationFailure', () async {
      dataSource.throwErrorOnJoin = true;
      dataSource.errorMessage =
          'Kode undangan tidak ditemukan. Mohon periksa kembali.';

      expect(
        () => repository.joinHousehold(
          inviteCode: 'WRONG1',
          userDisplayName: 'Dinda',
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            contains('Kode undangan tidak ditemukan'),
          ),
        ),
      );
    });

    test(
      '5. getHousehold & getMembers mengembalikan entitas lengkap',
      () async {
        await repository.createHousehold(
          name: 'Kost Gajayana',
          userDisplayName: 'Bima',
        );

        final household = await repository.getHousehold('house_abc');
        expect(household, isNotNull);
        expect(household!.name, 'Kost Gajayana');

        final members = await repository.getMembers('house_abc');
        expect(members.length, 1);
        expect(members.first.displayName, 'Bima');
      },
    );

    test('6. getUserHouseholdId mengembalikan ID rumah aktif', () async {
      await repository.createHousehold(
        name: 'Kost Gajayana',
        userDisplayName: 'Bima',
      );

      final hid = await repository.getUserHouseholdId('user_bima');
      expect(hid, 'house_abc');
    });
  });
}
