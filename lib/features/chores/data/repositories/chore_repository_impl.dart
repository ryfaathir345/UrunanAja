import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/chore_entity.dart';
import '../../domain/repositories/chore_repository.dart';
import '../datasources/chore_remote_data_source.dart';

class ChoreRepositoryImpl implements ChoreRepository {
  final ChoreRemoteDataSource remoteDataSource;

  ChoreRepositoryImpl({required this.remoteDataSource});

  @override
  Stream<List<ChoreEntity>> watchWeeklyChores({
    required String householdId,
    required String weekKey,
  }) {
    return remoteDataSource.watchWeeklyChores(
      householdId: householdId,
      weekKey: weekKey,
    );
  }

  @override
  Future<void> saveWeeklyChores({
    required String householdId,
    required String weekKey,
    required List<ChoreEntity> chores,
    required List<String> existingDocIdsToDelete,
  }) async {
    try {
      await remoteDataSource.saveWeeklyChores(
        householdId: householdId,
        weekKey: weekKey,
        chores: chores,
        existingDocIdsToDelete: existingDocIdsToDelete,
      );
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure('Gagal menyimpan jadwal piket: $e');
    }
  }

  @override
  Future<void> markChoreCompleted({
    required String householdId,
    required String choreId,
    required String actorUid,
  }) async {
    try {
      await remoteDataSource.markChoreCompleted(
        householdId: householdId,
        choreId: choreId,
        actorUid: actorUid,
      );
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure('Gagal menandai tugas piket selesai: $e');
    }
  }

  @override
  Future<void> updateChoreTasks({
    required String householdId,
    required List<String> tasks,
  }) async {
    try {
      await remoteDataSource.updateChoreTasks(
        householdId: householdId,
        tasks: tasks,
      );
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure('Gagal memperbarui daftar tugas piket: $e');
    }
  }
}
