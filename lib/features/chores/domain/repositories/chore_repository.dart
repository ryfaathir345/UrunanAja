import '../entities/chore_entity.dart';

abstract class ChoreRepository {
  /// Stream jadwal piket untuk minggu [weekKey] (format `YYYY-MM-DD` Senin WIB).
  Stream<List<ChoreEntity>> watchWeeklyChores({
    required String householdId,
    required String weekKey,
  });

  /// Menyimpan atau merotasi ulang jadwal piket minggu berjalan secara atomik.
  Future<void> saveWeeklyChores({
    required String householdId,
    required String weekKey,
    required List<ChoreEntity> chores,
    required List<String> existingDocIdsToDelete,
  });

  /// Menandai satu tugas piket sebagai selesai.
  Future<void> markChoreCompleted({
    required String householdId,
    required String choreId,
    required String actorUid,
  });

  /// Memperbarui daftar tugas piket kustom pada rumah (OPN-003 / DEC-021, khusus koordinator).
  Future<void> updateChoreTasks({
    required String householdId,
    required List<String> tasks,
  });
}
