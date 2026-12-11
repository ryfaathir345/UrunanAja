import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;

  AuthRepositoryImpl({required this.remoteDataSource});

  UserEntity _mapFirebaseUser(User user) {
    return UserEntity(
      id: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      photoUrl: user.photoURL,
      emailVerified: user.emailVerified,
      householdStatus: HouseholdStatus.unknown,
      householdId: null,
    );
  }

  @override
  Stream<UserEntity?> get authStateChanges {
    return remoteDataSource.authStateChanges.map((user) {
      return user != null ? _mapFirebaseUser(user) : null;
    });
  }

  @override
  UserEntity? get currentUser {
    final user = remoteDataSource.currentUser;
    return user != null ? _mapFirebaseUser(user) : null;
  }

  @override
  Future<UserEntity> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final user = await remoteDataSource.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _mapFirebaseUser(user);
    } on ServerException catch (e) {
      throw AuthFailure(e.message);
    } catch (e) {
      throw AuthFailure('Gagal masuk: ${e.toString()}');
    }
  }

  @override
  Future<UserEntity> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final user = await remoteDataSource.registerWithEmailAndPassword(
        name: name,
        email: email,
        password: password,
      );
      return _mapFirebaseUser(user);
    } on ServerException catch (e) {
      throw AuthFailure(e.message);
    } catch (e) {
      throw AuthFailure('Gagal mendaftar: ${e.toString()}');
    }
  }

  @override
  Future<UserEntity> signInWithGoogle() async {
    try {
      final user = await remoteDataSource.signInWithGoogle();
      return _mapFirebaseUser(user);
    } on ServerException catch (e) {
      throw AuthFailure(e.message);
    } catch (e) {
      throw AuthFailure('Google Sign-In gagal: ${e.toString()}');
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    try {
      await remoteDataSource.sendEmailVerification();
    } on ServerException catch (e) {
      throw AuthFailure(e.message);
    } catch (e) {
      throw AuthFailure('Gagal mengirim email verifikasi: ${e.toString()}');
    }
  }

  @override
  Future<UserEntity?> reloadUser() async {
    try {
      final user = await remoteDataSource.reloadUser();
      return user != null ? _mapFirebaseUser(user) : null;
    } on ServerException catch (e) {
      throw AuthFailure(e.message);
    } catch (e) {
      throw AuthFailure('Gagal memeriksa verifikasi email: ${e.toString()}');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await remoteDataSource.signOut();
    } on ServerException catch (e) {
      throw AuthFailure(e.message);
    } catch (e) {
      throw AuthFailure('Gagal keluar akun: ${e.toString()}');
    }
  }
}
