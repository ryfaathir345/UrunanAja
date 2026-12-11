enum ChoreStatus {
  belum('belum', 'Belum selesai'),
  selesai('selesai', 'Selesai');

  final String value;
  final String label;
  const ChoreStatus(this.value, this.label);

  static ChoreStatus fromValue(String value) {
    return value == 'selesai' ? ChoreStatus.selesai : ChoreStatus.belum;
  }
}

class ChoreEntity {
  final String id;
  final String householdId;
  final String weekKey;
  final DateTime weekStart;
  final int slotIndex;
  final String task;
  final String assigneeUid;
  final String assigneeName;
  final ChoreStatus status;
  final DateTime? doneAt;
  final String? doneByUid;
  final bool isFromCache;
  final bool hasPendingWrites;

  const ChoreEntity({
    required this.id,
    required this.householdId,
    required this.weekKey,
    required this.weekStart,
    required this.slotIndex,
    required this.task,
    required this.assigneeUid,
    required this.assigneeName,
    required this.status,
    this.doneAt,
    this.doneByUid,
    this.isFromCache = false,
    this.hasPendingWrites = false,
  });

  bool get isCompleted => status == ChoreStatus.selesai;

  static String buildDeterministicId({
    required String weekKey,
    required int slotIndex,
  }) => '${weekKey}_$slotIndex';
}
