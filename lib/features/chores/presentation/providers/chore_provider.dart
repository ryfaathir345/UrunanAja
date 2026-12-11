import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/services/firebase/firebase_providers.dart';
import '../../../household/domain/entities/household_member_entity.dart';
import '../../data/datasources/chore_remote_data_source.dart';
import '../../data/repositories/chore_repository_impl.dart';
import '../../domain/entities/chore_entity.dart';
import '../../domain/repositories/chore_repository.dart';
import '../../domain/usecases/complete_chore_usecase.dart';
import '../../domain/usecases/generate_weekly_rotation_usecase.dart';

final choreRemoteDataSourceProvider = Provider<ChoreRemoteDataSource>((ref) {
  return ChoreRemoteDataSourceImpl(
    firestoreService: ref.watch(firestoreServiceProvider),
  );
});

final choreRepositoryProvider = Provider<ChoreRepository>((ref) {
  return ChoreRepositoryImpl(
    remoteDataSource: ref.watch(choreRemoteDataSourceProvider),
  );
});

final generateWeeklyRotationUseCaseProvider =
    Provider<GenerateWeeklyRotationUseCase>((ref) {
      return const GenerateWeeklyRotationUseCase();
    });

final completeChoreUseCaseProvider = Provider<CompleteChoreUseCase>((ref) {
  return CompleteChoreUseCase(repository: ref.watch(choreRepositoryProvider));
});

final currentWeekWindowProvider = Provider<WeekWindowWib>((ref) {
  return ref
      .watch(generateWeeklyRotationUseCaseProvider)
      .computeWeekWindow(DateTime.now());
});

final weeklyChoresStreamProvider =
    StreamProvider.family<
      List<ChoreEntity>,
      ({String householdId, String weekKey})
    >((ref, args) {
      return ref
          .watch(choreRepositoryProvider)
          .watchWeeklyChores(
            householdId: args.householdId,
            weekKey: args.weekKey,
          );
    });

class ChoreActionNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() => null;

  Future<void> generateOrRotateSchedule({
    required String householdId,
    required List<HouseholdMemberEntity> members,
    required List<String> tasks,
    required List<ChoreEntity> existingChores,
    int rotationOffset = 0,
    DateTime? referenceDate,
  }) async {
    state = const AsyncLoading();
    try {
      final useCase = ref.read(generateWeeklyRotationUseCaseProvider);
      final now = referenceDate ?? DateTime.now();
      final window = useCase.computeWeekWindow(now);
      final generated = useCase.generate(
        householdId: householdId,
        members: members,
        tasks: tasks,
        referenceDate: now,
        rotationOffset: rotationOffset,
      );

      final newIds = generated.map((c) => c.id).toSet();
      final toDelete = existingChores
          .map((c) => c.id)
          .where((id) => !newIds.contains(id))
          .toList();

      await ref
          .read(choreRepositoryProvider)
          .saveWeeklyChores(
            householdId: householdId,
            weekKey: window.weekKey,
            chores: generated,
            existingDocIdsToDelete: toDelete,
          );
      state = const AsyncData(null);
    } catch (e, stack) {
      final failure = e is Failure
          ? e
          : ServerFailure('Gagal membuat jadwal piket: $e');
      state = AsyncError(failure, stack);
      rethrow;
    }
  }

  Future<void> markCompleted({
    required ChoreEntity chore,
    required String actorUid,
    required bool isCoordinator,
  }) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(completeChoreUseCaseProvider)
          .call(chore: chore, actorUid: actorUid, isCoordinator: isCoordinator);
      state = const AsyncData(null);
    } catch (e, stack) {
      final failure = e is Failure
          ? e
          : ServerFailure('Gagal menandai tugas piket selesai: $e');
      state = AsyncError(failure, stack);
      rethrow;
    }
  }

  Future<void> updateCustomTasks({
    required String householdId,
    required List<String> rawTasks,
    required List<HouseholdMemberEntity> members,
    required List<ChoreEntity> existingChores,
    int rotationOffset = 0,
  }) async {
    state = const AsyncLoading();
    try {
      final useCase = ref.read(generateWeeklyRotationUseCaseProvider);
      final validated = useCase.validateTasks(rawTasks);

      await ref
          .read(choreRepositoryProvider)
          .updateChoreTasks(householdId: householdId, tasks: validated);

      if (members.isNotEmpty) {
        final now = DateTime.now();
        final window = useCase.computeWeekWindow(now);
        final regenerated = useCase.generate(
          householdId: householdId,
          members: members,
          tasks: validated,
          referenceDate: now,
          rotationOffset: rotationOffset,
        );
        final newIds = regenerated.map((c) => c.id).toSet();
        final toDelete = existingChores
            .map((c) => c.id)
            .where((id) => !newIds.contains(id))
            .toList();

        await ref
            .read(choreRepositoryProvider)
            .saveWeeklyChores(
              householdId: householdId,
              weekKey: window.weekKey,
              chores: regenerated,
              existingDocIdsToDelete: toDelete,
            );
      }

      state = const AsyncData(null);
    } catch (e, stack) {
      final failure = e is Failure
          ? e
          : ServerFailure('Gagal memperbarui daftar tugas piket: $e');
      state = AsyncError(failure, stack);
      rethrow;
    }
  }
}

final choreActionNotifierProvider =
    AsyncNotifierProvider<ChoreActionNotifier, void>(ChoreActionNotifier.new);
