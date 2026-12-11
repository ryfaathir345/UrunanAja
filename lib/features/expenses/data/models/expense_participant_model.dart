import '../../domain/entities/expense_participant.dart';

class ExpenseParticipantModel extends ExpenseParticipant {
  const ExpenseParticipantModel({
    required super.uid,
    required super.displayName,
    required super.share,
  });

  factory ExpenseParticipantModel.fromEntity(ExpenseParticipant entity) {
    return ExpenseParticipantModel(
      uid: entity.uid,
      displayName: entity.displayName,
      share: entity.share,
    );
  }

  factory ExpenseParticipantModel.fromMap(Map<String, dynamic> map) {
    final rawShare = map['share'];
    return ExpenseParticipantModel(
      uid: map['uid'] as String? ?? '',
      displayName: map['displayName'] as String? ?? 'Anggota',
      share: rawShare is int ? rawShare : (rawShare as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {'uid': uid, 'displayName': displayName, 'share': share};
  }
}
