import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/services/firebase/firebase_providers.dart';
import '../../../household/presentation/providers/household_provider.dart';
import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  final firebaseAuthService = ref.watch(authServiceProvider);
  final googleAuthClient = ref.watch(googleAuthClientProvider);
  return AuthRemoteDataSourceImpl(
    firebaseAuthService: firebaseAuthService,
    googleAuthClient: googleAuthClient,
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final remoteDataSource = ref.watch(authRemoteDataSourceProvider);
  return AuthRepositoryImpl(remoteDataSource: remoteDataSource);
});

final authStateChangesProvider = StreamProvider<UserEntity?>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.authStateChanges;
});

class AuthNotifier extends AsyncNotifier<UserEntity?> {
  late final AuthRepository _repository;
  ProviderSubscription<AsyncValue<String?>>? _householdSubscription;
  StreamSubscription<String>? _fcmRefreshSubscription;
  String? _syncedFcmUid;

  void _listenToHousehold(String uid, UserEntity baseUser) {
    _householdSubscription?.close();
    _householdSubscription = ref.listen<AsyncValue<String?>>(
      userHouseholdIdStreamProvider(uid),
      (previous, next) {
        next.whenData((hid) {
          final currentUser = state.asData?.value ?? baseUser;
          if (hid != null && hid.isNotEmpty) {
            state = AsyncData(
              currentUser.copyWith(
                householdStatus: HouseholdStatus.hasHousehold,
                householdId: hid,
              ),
            );
          } else {
            state = AsyncData(
              currentUser.copyWith(
                householdStatus: HouseholdStatus.noHousehold,
                householdId: null,
              ),
            );
          }
        });
      },
    );
  }

  Future<void> _syncFcmToken(UserEntity user) async {
    if (!user.emailVerified || _syncedFcmUid == user.id) return;
    if (Firebase.apps.isEmpty) return;

    _syncedFcmUid = user.id;
    try {
      final messaging = ref.read(messagingServiceProvider);
      final firestoreService = ref.read(firestoreServiceProvider);
      await messaging.initialize();
      final token = await messaging.getFcmToken();

      if (token != null && token.isNotEmpty) {
        await firestoreService.usersCollection.doc(user.id).set({
          'displayName': user.displayName ?? 'Pengguna',
          'email': user.email,
          'fcmTokens': FieldValue.arrayUnion([token]),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      await _fcmRefreshSubscription?.cancel();
      _fcmRefreshSubscription = messaging.onTokenRefresh.listen((newToken) {
        if (newToken.isEmpty) return;
        firestoreService.usersCollection
            .doc(user.id)
            .set({
              'fcmTokens': FieldValue.arrayUnion([newToken]),
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true))
            .catchError((Object e) {
              debugPrint('Gagal menyegarkan FCM token: $e');
            });
      });
    } catch (e) {
      debugPrint('Sinkronisasi FCM token dilewati: $e');
    }
  }

  void _clearSubscriptions() {
    _householdSubscription?.close();
    _householdSubscription = null;
    _fcmRefreshSubscription?.cancel();
    _fcmRefreshSubscription = null;
    _syncedFcmUid = null;
  }

  @override
  FutureOr<UserEntity?> build() async {
    _repository = ref.watch(authRepositoryProvider);

    ref.onDispose(_clearSubscriptions);

    // Dengarkan stream authStateChanges agar state terbarui otomatis secara real-time
    ref.listen(authStateChangesProvider, (previous, next) {
      next.when(
        data: (user) {
          if (user != null) {
            _listenToHousehold(user.id, user);
            unawaited(_syncFcmToken(user));
            state = AsyncData(user);
          } else {
            _clearSubscriptions();
            state = const AsyncData(null);
          }
        },
        error: (err, stack) => state = AsyncError(err, stack),
        loading: () {},
      );
    });

    final current = _repository.currentUser;
    if (current != null) {
      _listenToHousehold(current.id, current);
      unawaited(_syncFcmToken(current));
    }
    return current;
  }

  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    try {
      final user = await _repository.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      _listenToHousehold(user.id, user);
      unawaited(_syncFcmToken(user));
      state = AsyncData(user);
    } catch (e, stack) {
      final failure = e is AuthFailure ? e : AuthFailure(e.toString());
      state = AsyncError(failure, stack);
      rethrow;
    }
  }

  Future<void> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    try {
      final user = await _repository.registerWithEmailAndPassword(
        name: name,
        email: email,
        password: password,
      );
      _listenToHousehold(user.id, user);
      unawaited(_syncFcmToken(user));
      state = AsyncData(user);
    } catch (e, stack) {
      final failure = e is AuthFailure ? e : AuthFailure(e.toString());
      state = AsyncError(failure, stack);
      rethrow;
    }
  }

  Future<void> signInWithGoogle() async {
    state = const AsyncLoading();
    try {
      final user = await _repository.signInWithGoogle();
      _listenToHousehold(user.id, user);
      unawaited(_syncFcmToken(user));
      state = AsyncData(user);
    } catch (e, stack) {
      final failure = e is AuthFailure ? e : AuthFailure(e.toString());
      state = AsyncError(failure, stack);
      rethrow;
    }
  }

  Future<void> sendEmailVerification() async {
    await _repository.sendEmailVerification();
  }

  Future<bool> reloadUser() async {
    final refreshed = await _repository.reloadUser();
    if (refreshed != null) {
      final previous = state.asData?.value;
      final merged = refreshed.copyWith(
        householdStatus: previous?.householdStatus ?? refreshed.householdStatus,
        householdId: previous?.householdId ?? refreshed.householdId,
      );
      state = AsyncData(merged);
      if (merged.emailVerified) {
        _listenToHousehold(merged.id, merged);
        unawaited(_syncFcmToken(merged));
      }
      return merged.emailVerified;
    }
    return false;
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    try {
      _clearSubscriptions();
      await _repository.signOut();
      state = const AsyncData(null);
    } catch (e, stack) {
      final failure = e is AuthFailure ? e : AuthFailure(e.toString());
      state = AsyncError(failure, stack);
      rethrow;
    }
  }
}

final authNotifierProvider = AsyncNotifierProvider<AuthNotifier, UserEntity?>(
  AuthNotifier.new,
);
