import 'expense_category.dart';
import 'expense_participant.dart';
import 'split_mode.dart';

class ExpenseEntity {
  final String id;
  final String householdId;
  final String title;
  final int amountTotal;
  final ExpenseCategory category;
  final String? storeName;
  final String payerUid;
  final SplitMode splitMode;
  final List<ExpenseParticipant> participants;
  final List<String> participantUids;
  final String? receiptPath;
  final String createdBy;
  final DateTime createdAt;
  final bool isFromCache;
  final bool hasPendingWrites;

  const ExpenseEntity({
    required this.id,
    required this.householdId,
    required this.title,
    required this.amountTotal,
    required this.category,
    this.storeName,
    required this.payerUid,
    required this.splitMode,
    required this.participants,
    required this.participantUids,
    this.receiptPath,
    required this.createdBy,
    required this.createdAt,
    this.isFromCache = false,
    this.hasPendingWrites = false,
  });

  String get payerName {
    final payer = participants.where((p) => p.uid == payerUid).firstOrNull;
    return payer?.displayName ?? 'Anggota';
  }
}
