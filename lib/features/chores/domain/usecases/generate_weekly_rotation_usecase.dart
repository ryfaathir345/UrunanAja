import '../../../../core/errors/failures.dart';
import '../../../household/domain/entities/household_member_entity.dart';
import '../entities/chore_entity.dart';

class WeekWindowWib {
  final DateTime weekStart;
  final DateTime weekEnd;
  final String weekKey;
  final int weekNumber;

  const WeekWindowWib({
    required this.weekStart,
    required this.weekEnd,
    required this.weekKey,
    required this.weekNumber,
  });
}

/// Use case domain murni untuk penjadwalan piket rotasi mingguan *round-robin*
/// sesuai PRD P0-8 dan DEC-021 (OPN-003 Opsi B: 4 tugas baku + kustom dinamis).
class GenerateWeeklyRotationUseCase {
  static const List<String> defaultTasks = [
    'Cuci piring',
    'Sapu & pel',
    'Buang sampah',
    'Bersihkan kamar mandi',
  ];

  static const int minTaskLength = 3;
  static const int maxTaskLength = 40;
  static const int maxTaskCount = 12;

  const GenerateWeeklyRotationUseCase();

  /// Menghitung batas minggu berjalan berdasarkan zona waktu Asia/Jakarta (WIB, UTC+7),
  /// dimulai hari Senin pukul 00:00 WIB.
  WeekWindowWib computeWeekWindow(DateTime now) {
    final wibNow = now.toUtc().add(const Duration(hours: 7));
    final daysFromMonday = wibNow.weekday - DateTime.monday;
    final mondayWibDate = DateTime.utc(
      wibNow.year,
      wibNow.month,
      wibNow.day,
    ).subtract(Duration(days: daysFromMonday));

    final weekStartUtc = mondayWibDate.subtract(const Duration(hours: 7));
    final sundayWibDate = mondayWibDate.add(const Duration(days: 6));

    final monthStr = mondayWibDate.month.toString().padLeft(2, '0');
    final dayStr = mondayWibDate.day.toString().padLeft(2, '0');
    final weekKey = '${mondayWibDate.year}-$monthStr-$dayStr';

    final epochMonday = DateTime.utc(2026, 1, 5);
    final weekNumber = mondayWibDate.difference(epochMonday).inDays ~/ 7;

    return WeekWindowWib(
      weekStart: weekStartUtc,
      weekEnd: sundayWibDate,
      weekKey: weekKey,
      weekNumber: weekNumber,
    );
  }

  /// Memvalidasi daftar tugas piket kustom (DEC-021: 1..12 tugas, 3..40 karakter, unik).
  List<String> validateTasks(List<String> rawTasks) {
    if (rawTasks.isEmpty) {
      throw const ValidationFailure('Minimal harus ada 1 jenis tugas piket.');
    }
    if (rawTasks.length > maxTaskCount) {
      throw const ValidationFailure('Maksimal 12 jenis tugas piket per rumah.');
    }

    final normalized = <String>[];
    final seenLower = <String>{};

    for (final raw in rawTasks) {
      final trimmed = raw.trim();
      if (trimmed.length < minTaskLength || trimmed.length > maxTaskLength) {
        throw const ValidationFailure(
          'Nama tugas piket wajib 3 sampai 40 karakter.',
        );
      }
      if (!seenLower.add(trimmed.toLowerCase())) {
        throw ValidationFailure('Tugas "$trimmed" sudah ada di daftar.');
      }
      normalized.add(trimmed);
    }

    return normalized;
  }

  /// Menghasilkan jadwal piket mingguan round-robin.
  /// - Anggota diurutkan berdasarkan `joinOrder` menaik.
  /// - Jika anggota > 1, indeks bergeser 1 setiap minggu sehingga tidak ada
  ///   anggota yang mendapat tugas yang sama dua minggu berturut-turut.
  /// - Jika hanya 1 anggota, seluruh tugas ditugaskan ke anggota tersebut tanpa error.
  List<ChoreEntity> generate({
    required String householdId,
    required List<HouseholdMemberEntity> members,
    required List<String> tasks,
    required DateTime referenceDate,
    int rotationOffset = 0,
  }) {
    if (members.isEmpty) {
      throw const ValidationFailure(
        'Minimal satu anggota rumah diperlukan untuk membuat jadwal piket.',
      );
    }

    final effectiveTasks = validateTasks(tasks.isEmpty ? defaultTasks : tasks);

    final sortedMembers = [...members]
      ..sort((a, b) {
        final orderCmp = a.joinOrder.compareTo(b.joinOrder);
        return orderCmp != 0 ? orderCmp : a.uid.compareTo(b.uid);
      });

    final window = computeWeekWindow(referenceDate);
    final shift = window.weekNumber + rotationOffset;
    final memberCount = sortedMembers.length;

    return List.generate(effectiveTasks.length, (slotIndex) {
      final memberIdx =
          ((slotIndex + shift) % memberCount + memberCount) % memberCount;
      final assignee = sortedMembers[memberIdx];

      return ChoreEntity(
        id: ChoreEntity.buildDeterministicId(
          weekKey: window.weekKey,
          slotIndex: slotIndex,
        ),
        householdId: householdId,
        weekKey: window.weekKey,
        weekStart: window.weekStart,
        slotIndex: slotIndex,
        task: effectiveTasks[slotIndex],
        assigneeUid: assignee.uid,
        assigneeName: assignee.displayName,
        status: ChoreStatus.belum,
      );
    });
  }
}
