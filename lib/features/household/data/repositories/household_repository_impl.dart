import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/phone_validator.dart';
import '../../domain/entities/household_entity.dart';
import '../../domain/entities/household_member_entity.dart';
import '../../domain/repositories/household_repository.dart';
import '../datasources/household_remote_data_source.dart';

class HouseholdRepositoryImpl implements HouseholdRepository {
  final HouseholdRemoteDataSource remoteDataSource;

  HouseholdRepositoryImpl({required this.remoteDataSource});

  @override
  Future<HouseholdEntity> createHousehold({
    required String name,
    required String userDisplayName,
  }) async {
    try {
      return await remoteDataSource.createHousehold(
        name: name,
        userDisplayName: userDisplayName,
      );
    } on ServerException catch (e) {
      throw ValidationFailure(e.message);
    } catch (e) {
      throw ServerFailure('Gagal membuat rumah kontrakan: ${e.toString()}');
    }
  }

  @override
  Future<HouseholdEntity> joinHousehold({
    required String inviteCode,
    required String userDisplayName,
  }) async {
    try {
      return await remoteDataSource.joinHousehold(
        inviteCode: inviteCode,
        userDisplayName: userDisplayName,
      );
    } on ServerException catch (e) {
      throw ValidationFailure(e.message);
    } catch (e) {
      throw ServerFailure('Gagal bergabung ke rumah: ${e.toString()}');
    }
  }

  @override
  Future<HouseholdEntity?> getHousehold(String householdId) async {
    try {
      return await remoteDataSource.getHousehold(householdId);
    } catch (e) {
      return null;
    }
  }

  @override
  Stream<HouseholdEntity?> watchHousehold(String householdId) {
    return remoteDataSource.watchHousehold(householdId);
  }

  @override
  Future<List<HouseholdMemberEntity>> getMembers(String householdId) async {
    try {
      return await remoteDataSource.getMembers(householdId);
    } catch (e) {
      return [];
    }
  }

  @override
  Stream<List<HouseholdMemberEntity>> watchMembers(String householdId) {
    return remoteDataSource.watchMembers(householdId);
  }

  @override
  Future<String?> getUserHouseholdId(String uid) async {
    return remoteDataSource.getUserHouseholdId(uid);
  }

  @override
  Stream<String?> watchUserHouseholdId(String uid) {
    return remoteDataSource.watchUserHouseholdId(uid);
  }

  @override
  Future<void> updateMemberPhone({
    required String householdId,
    required String uid,
    required String phone,
  }) async {
    final normalized = PhoneValidator.validateAndNormalize(phone);
    try {
      await remoteDataSource.updateMemberPhone(
        householdId: householdId,
        uid: uid,
        phone: normalized,
      );
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure('Gagal memperbarui nomor telepon: $e');
    }
  }
}
