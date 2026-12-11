enum DebtStatus {
  belumBayar('belum_bayar', 'Belum bayar'),
  menungguKonfirmasi('menunggu_konfirmasi', 'Menunggu konfirmasi'),
  lunas('lunas', 'Lunas');

  final String value;
  final String label;
  const DebtStatus(this.value, this.label);

  static DebtStatus fromValue(String value) {
    return DebtStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => DebtStatus.belumBayar,
    );
  }
}

class DebtEntity {
  /// ID deterministik `${transactionId}_${fromUid}` (DEC-019).
  final String id;
  final String transactionId;
  final String householdId;
  final String fromUid;
  final String toUid;

  /// Nominal utang dalam satuan rupiah bulat (integer > 0).
  final int amount;
  final DebtStatus status;
  final DateTime? paidMarkedAt;
  final DateTime? confirmedAt;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isFromCache;
  final bool hasPendingWrites;

  const DebtEntity({
    required this.id,
    required this.transactionId,
    required this.householdId,
    required this.fromUid,
    required this.toUid,
    required this.amount,
    required this.status,
    this.paidMarkedAt,
    this.confirmedAt,
    required this.createdAt,
    this.updatedAt,
    this.isFromCache = false,
    this.hasPendingWrites = false,
  });

  bool get isSettled => status == DebtStatus.lunas;
  bool get isAwaitingConfirmation => status == DebtStatus.menungguKonfirmasi;
  bool get isUnpaid => status == DebtStatus.belumBayar;

  static String buildDeterministicId({
    required String transactionId,
    required String fromUid,
  }) => '${transactionId}_$fromUid';
}
