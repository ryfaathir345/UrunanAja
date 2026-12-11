import '../entities/household_entity.dart';
import '../entities/household_member_entity.dart';

abstract class HouseholdRepository {
  Future<HouseholdEntity> createHousehold({
    required String name,
    required String userDisplayName,
  });

  Future<HouseholdEntity> joinHousehold({
    required String inviteCode,
    required String userDisplayName,
  });

  Future<HouseholdEntity?> getHousehold(String householdId);

  Stream<HouseholdEntity?> watchHousehold(String householdId);

  Future<List<HouseholdMemberEntity>> getMembers(String householdId);

  Stream<List<HouseholdMemberEntity>> watchMembers(String householdId);

  Future<String?> getUserHouseholdId(String uid);

  Stream<String?> watchUserHouseholdId(String uid);

  Future<void> updateMemberPhone({
    required String householdId,
    required String uid,
    required String phone,
  });
}
