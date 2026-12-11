import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/services/firebase/firebase_providers.dart';
import '../../data/datasources/household_remote_data_source.dart';
import '../../data/repositories/household_repository_impl.dart';
import '../../domain/entities/household_entity.dart';
import '../../domain/entities/household_member_entity.dart';
import '../../domain/repositories/household_repository.dart';

final householdRemoteDataSourceProvider = Provider<HouseholdRemoteDataSource>((
  ref,
) {
  final firestoreService = ref.watch(firestoreServiceProvider);
  final authService = ref.watch(authServiceProvider);
  return HouseholdRemoteDataSourceImpl(
    firestoreService: firestoreService,
    authService: authService,
  );
});

final householdRepositoryProvider = Provider<HouseholdRepository>((ref) {
  final remoteDataSource = ref.watch(householdRemoteDataSourceProvider);
  return HouseholdRepositoryImpl(remoteDataSource: remoteDataSource);
});

/// Stream ID rumah pengguna aktif dari koleksi users/{uid}
final userHouseholdIdStreamProvider = StreamProvider.family<String?, String>((
  ref,
  uid,
) {
  final repository = ref.watch(householdRepositoryProvider);
  return repository.watchUserHouseholdId(uid);
});

/// Stream data rumah aktif
final currentHouseholdStreamProvider =
    StreamProvider.family<HouseholdEntity?, String>((ref, householdId) {
      final repository = ref.watch(householdRepositoryProvider);
      return repository.watchHousehold(householdId);
    });

/// Stream daftar anggota rumah aktif
final currentHouseholdMembersStreamProvider =
    StreamProvider.family<List<HouseholdMemberEntity>, String>((
      ref,
      householdId,
    ) {
      final repository = ref.watch(householdRepositoryProvider);
      return repository.watchMembers(householdId);
    });

class HouseholdNotifier extends AsyncNotifier<HouseholdEntity?> {
  late final HouseholdRepository _repository;

  @override
  FutureOr<HouseholdEntity?> build() async {
    _repository = ref.watch(householdRepositoryProvider);
    return null;
  }

  Future<HouseholdEntity> createHousehold({
    required String name,
    required String userDisplayName,
  }) async {
    state = const AsyncLoading();
    try {
      final household = await _repository.createHousehold(
        name: name,
        userDisplayName: userDisplayName,
      );
      state = AsyncData(household);
      return household;
    } catch (e, stack) {
      final failure = e is Failure
          ? e
          : ServerFailure('Gagal membuat rumah: $e');
      state = AsyncError(failure, stack);
      rethrow;
    }
  }

  Future<HouseholdEntity> joinHousehold({
    required String inviteCode,
    required String userDisplayName,
  }) async {
    state = const AsyncLoading();
    try {
      final household = await _repository.joinHousehold(
        inviteCode: inviteCode,
        userDisplayName: userDisplayName,
      );
      state = AsyncData(household);
      return household;
    } catch (e, stack) {
      final failure = e is Failure
          ? e
          : ServerFailure('Gagal bergabung ke rumah: $e');
      state = AsyncError(failure, stack);
      rethrow;
    }
  }

  Future<void> updateMemberPhone({
    required String householdId,
    required String uid,
    required String phone,
  }) async {
    await _repository.updateMemberPhone(
      householdId: householdId,
      uid: uid,
      phone: phone,
    );
  }
}

final householdNotifierProvider =
    AsyncNotifierProvider<HouseholdNotifier, HouseholdEntity?>(
      HouseholdNotifier.new,
    );
