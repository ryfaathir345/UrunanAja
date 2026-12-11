import '../../../../core/errors/failures.dart';
import '../entities/chore_entity.dart';
import '../repositories/chore_repository.dart';

class CompleteChoreUseCase {
  final ChoreRepository repository;

  const CompleteChoreUseCase({required this.repository});

  Future<void> call({
    required ChoreEntity chore,
    required String actorUid,
    required bool isCoordinator,
  }) async {
    if (chore.isCompleted) {
      throw const ValidationFailure('Tugas piket ini sudah ditandai selesai.');
    }
    if (actorUid != chore.assigneeUid && !isCoordinator) {
      throw const ValidationFailure(
        'Hanya anggota yang bertugas atau koordinator yang dapat menandai selesai.',
      );
    }

    await repository.markChoreCompleted(
      householdId: chore.householdId,
      choreId: chore.id,
      actorUid: actorUid,
    );
  }
}
