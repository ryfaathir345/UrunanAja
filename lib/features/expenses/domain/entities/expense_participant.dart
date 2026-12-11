class ExpenseParticipant {
  final String uid;
  final String displayName;

  /// Nominal tanggungan dalam satuan rupiah bulat (integer >= 0).
  /// Sesuai DEC-020, pembayar utama boleh memiliki share 0 pada custom split.
  final int share;

  const ExpenseParticipant({
    required this.uid,
    required this.displayName,
    required this.share,
  });

  ExpenseParticipant copyWith({String? uid, String? displayName, int? share}) {
    return ExpenseParticipant(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      share: share ?? this.share,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExpenseParticipant &&
          runtimeType == other.runtimeType &&
          uid == other.uid &&
          displayName == other.displayName &&
          share == other.share;

  @override
  int get hashCode => Object.hash(uid, displayName, share);
}
