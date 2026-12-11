import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/services/firebase/firestore_service.dart';
import '../../domain/entities/chore_entity.dart';
import '../models/chore_model.dart';

abstract class ChoreRemoteDataSource {
  Stream<List<ChoreEntity>> watchWeeklyChores({
    required String householdId,
    required String weekKey,
  });

  Future<void> saveWeeklyChores({
    required String householdId,
    required String weekKey,
    required List<ChoreEntity> chores,
    required List<String> existingDocIdsToDelete,
  });

  Future<void> markChoreCompleted({
    required String householdId,
    required String choreId,
    required String actorUid,
  });

  Future<void> updateChoreTasks({
    required String householdId,
    required List<String> tasks,
  });
}

class ChoreRemoteDataSourceImpl implements ChoreRemoteDataSource {
  final FirestoreService firestoreService;

  ChoreRemoteDataSourceImpl({required this.firestoreService});

  @override
  Stream<List<ChoreEntity>> watchWeeklyChores({
    required String householdId,
    required String weekKey,
  }) {
    return firestoreService
        .choresCollection(householdId)
        .where('weekKey', isEqualTo: weekKey)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
          final items = snap.docs
              .map(
                (doc) => ChoreModel.fromFirestore(
                  doc,
                  isFromCache: snap.metadata.isFromCache,
                ),
              )
              .toList();
          items.sort((a, b) => a.slotIndex.compareTo(b.slotIndex));
          return items;
        });
  }

  @override
  Future<void> saveWeeklyChores({
    required String householdId,
    required String weekKey,
    required List<ChoreEntity> chores,
    required List<String> existingDocIdsToDelete,
  }) async {
    try {
      final batch = firestoreService.firestore.batch();
      final col = firestoreService.choresCollection(householdId);

      for (final oldId in existingDocIdsToDelete) {
        batch.delete(col.doc(oldId));
      }

      for (final chore in chores) {
        final model = ChoreModel.fromEntity(chore);
        batch.set(col.doc(chore.id), model.toFirestoreMap());
      }

      await batch.commit();
    } on FirebaseException catch (e) {
      throw ServerException(_mapFirestoreError(e));
    } catch (e) {
      throw ServerException('Gagal menyimpan jadwal piket: $e');
    }
  }

  @override
  Future<void> markChoreCompleted({
    required String householdId,
    required String choreId,
    required String actorUid,
  }) async {
    try {
      await firestoreService.choresCollection(householdId).doc(choreId).update({
        'status': ChoreStatus.selesai.value,
        'doneAt': FieldValue.serverTimestamp(),
        'doneByUid': actorUid,
      });
    } on FirebaseException catch (e) {
      throw ServerException(_mapFirestoreError(e));
    } catch (e) {
      throw ServerException('Gagal menandai tugas piket selesai: $e');
    }
  }

  @override
  Future<void> updateChoreTasks({
    required String householdId,
    required List<String> tasks,
  }) async {
    try {
      await firestoreService.householdsCollection.doc(householdId).update({
        'choreTasks': tasks,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw ServerException(_mapFirestoreError(e));
    } catch (e) {
      throw ServerException('Gagal memperbarui daftar tugas piket: $e');
    }
  }

  String _mapFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Hanya anggota bertugas atau koordinator yang dapat melakukan tindakan ini.';
      case 'unavailable':
        return 'Koneksi tidak tersedia. Perubahan akan disinkronkan saat online.';
      case 'not-found':
        return 'Jadwal piket tidak ditemukan.';
      default:
        return e.message ?? 'Terjadi kesalahan pada jadwal piket.';
    }
  }
}
