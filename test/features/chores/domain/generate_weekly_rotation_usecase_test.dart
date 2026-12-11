import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/features/chores/domain/entities/chore_entity.dart';
import 'package:urunanaja/features/chores/domain/repositories/chore_repository.dart';
import 'package:urunanaja/features/chores/domain/usecases/complete_chore_usecase.dart';
import 'package:urunanaja/features/chores/domain/usecases/generate_weekly_rotation_usecase.dart';
import 'package:urunanaja/features/household/domain/entities/household_member_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_role.dart';

class _FakeChoreRepository implements ChoreRepository {
  String? completedChoreId;

  @override
  Future<void> markChoreCompleted({
    required String householdId,
    required String choreId,
    required String actorUid,
  }) async {
    completedChoreId = choreId;
  }

  @override
  Future<void> saveWeeklyChores({
    required String householdId,
    required String weekKey,
    required List<ChoreEntity> chores,
    required List<String> existingDocIdsToDelete,
  }) async {}

  @override
  Future<void> updateChoreTasks({
    required String householdId,
    required List<String> tasks,
  }) async {}

  @override
  Stream<List<ChoreEntity>> watchWeeklyChores({
    required String householdId,
    required String weekKey,
  }) => const Stream.empty();
}

void main() {
  const rotationUseCase = GenerateWeeklyRotationUseCase();

  final members = [
    HouseholdMemberEntity(
      uid: 'u_bima',
      displayName: 'Bima',
      role: HouseholdRole.coordinator,
      joinOrder: 1,
      joinedAt: DateTime(2026, 11, 1),
    ),
    HouseholdMemberEntity(
      uid: 'u_dinda',
      displayName: 'Dinda',
      role: HouseholdRole.member,
      joinOrder: 2,
      joinedAt: DateTime(2026, 11, 2),
    ),
    HouseholdMemberEntity(
      uid: 'u_rizky',
      displayName: 'Rizky',
      role: HouseholdRole.member,
      joinOrder: 3,
      joinedAt: DateTime(2026, 11, 3),
    ),
    HouseholdMemberEntity(
      uid: 'u_ayu',
      displayName: 'Ayu',
      role: HouseholdRole.member,
      joinOrder: 4,
      joinedAt: DateTime(2026, 11, 4),
    ),
  ];

  group('GenerateWeeklyRotationUseCase (P0-8 & DEC-021)', () {
    test('Positif: Pergantian minggu menggeser rotasi tanpa tugas berulang berturut-turut', () {
      final week1 = rotationUseCase.generate(
        householdId: 'kos_1',
        members: members,
        tasks: GenerateWeeklyRotationUseCase.defaultTasks,
        referenceDate: DateTime.utc(2026, 12, 7, 10),
      );
      final week2 = rotationUseCase.generate(
        householdId: 'kos_1',
        members: members,
        tasks: GenerateWeeklyRotationUseCase.defaultTasks,
        referenceDate: DateTime.utc(2026, 12, 14, 10),
      );

      expect(week1.length, 4);
      expect(week2.length, 4);
      expect(week1.first.weekKey, '2026-12-07');
      expect(week2.first.weekKey, '2026-12-14');

      for (var i = 0; i < week1.length; i++) {
        expect(week2[i].assigneeUid, isNot(week1[i].assigneeUid));
      }
    });

    test('Positif (DEC-021): Mendukung tugas kustom dinamis koordinator', () {
      final customTasks = [
        'Kuras bak mandi',
        'Lap kaca jendela',
        'Cuci piring',
      ];
      final schedule = rotationUseCase.generate(
        householdId: 'kos_1',
        members: members,
        tasks: customTasks,
        referenceDate: DateTime.utc(2026, 12, 7),
      );

      expect(schedule.length, 3);
      expect(schedule.map((c) => c.task).toList(), customTasks);
    });

    test('Edge case: Rumah hanya 1 anggota tetap mendapat seluruh tugas tanpa error', () {
      final singleMember = [members.first];
      final schedule = rotationUseCase.generate(
        householdId: 'kos_1',
        members: singleMember,
        tasks: GenerateWeeklyRotationUseCase.defaultTasks,
        referenceDate: DateTime.utc(2026, 12, 7),
      );

      expect(schedule.length, 4);
      expect(schedule.every((c) => c.assigneeUid == 'u_bima'), isTrue);
    });

    test(
      'Negatif: Tugas kustom kosong, terlalu pendek, atau duplikat ditolak',
      () {
        expect(
          () => rotationUseCase.validateTasks(const []),
          throwsA(isA<ValidationFailure>()),
        );
        expect(
          () => rotationUseCase.validateTasks(const ['AB']),
          throwsA(isA<ValidationFailure>()),
        );
        expect(
          () => rotationUseCase.validateTasks(const [
            'Cuci piring',
            'cuci piring',
          ]),
          throwsA(isA<ValidationFailure>()),
        );
      },
    );
  });

  group('CompleteChoreUseCase (P0-8 Otorisasi)', () {
    final sampleChore = ChoreEntity(
      id: '2026-12-07_0',
      householdId: 'kos_1',
      weekKey: '2026-12-07',
      weekStart: DateTime.utc(2026, 12, 6, 17),
      slotIndex: 0,
      task: 'Cuci piring',
      assigneeUid: 'u_dinda',
      assigneeName: 'Dinda',
      status: ChoreStatus.belum,
    );

    test('Positif: Anggota bertugas dapat menandai selesai', () async {
      final repo = _FakeChoreRepository();
      final useCase = CompleteChoreUseCase(repository: repo);

      await useCase.call(
        chore: sampleChore,
        actorUid: 'u_dinda',
        isCoordinator: false,
      );
      expect(repo.completedChoreId, '2026-12-07_0');
    });

    test(
      'Negatif: Anggota lain yang bukan bertugas & bukan koordinator ditolak',
      () async {
        final repo = _FakeChoreRepository();
        final useCase = CompleteChoreUseCase(repository: repo);

        expect(
          () => useCase.call(
            chore: sampleChore,
            actorUid: 'u_rizky',
            isCoordinator: false,
          ),
          throwsA(isA<ValidationFailure>()),
        );
      },
    );
  });
}
