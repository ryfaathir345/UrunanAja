import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/services/firebase/firebase_auth_service.dart';

abstract class AuthRemoteDataSource {
  Stream<User?> get authStateChanges;
  User? get currentUser;
  Future<User> signInWithEmailAndPassword({
    required String email,
    required String password,
  });
  Future<User> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  });
  Future<void> signOut();
  Future<User> signInWithGoogle();
  Future<void> sendEmailVerification();
  Future<User?> reloadUser();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuthService firebaseAuthService;
  final GoogleAuthClient googleAuthClient;

  AuthRemoteDataSourceImpl({
    required this.firebaseAuthService,
    GoogleAuthClient? googleAuthClient,
  }) : googleAuthClient = googleAuthClient ?? GoogleAuthClientImpl();

  @override
  Stream<User?> get authStateChanges => firebaseAuthService.authStateChanges;

  @override
  User? get currentUser => firebaseAuthService.currentUser;

  @override
  Future<User> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await firebaseAuthService.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (credential.user == null) {
        throw const ServerException('Pengguna tidak ditemukan setelah login');
      }
      return credential.user!;
    } on FirebaseAuthException catch (e) {
      throw ServerException(_mapFirebaseError(e));
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException('Gagal masuk: ${e.toString()}');
    }
  }

  @override
  Future<User> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await firebaseAuthService
          .createUserWithEmailAndPassword(email: email, password: password);
      if (credential.user == null) {
        throw const ServerException(
          'Pengguna tidak terbentuk setelah registrasi',
        );
      }
      await firebaseAuthService.updateDisplayName(name);
      await firebaseAuthService.sendEmailVerification();
      return firebaseAuthService.currentUser ?? credential.user!;
    } on FirebaseAuthException catch (e) {
      throw ServerException(_mapFirebaseError(e));
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException('Gagal mendaftar: ${e.toString()}');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await googleAuthClient.signOut();
      await firebaseAuthService.signOut();
    } catch (e) {
      throw ServerException('Gagal keluar akun: ${e.toString()}');
    }
  }

  @override
  Future<User> signInWithGoogle() async {
    try {
      final tokens = await googleAuthClient.signIn();
      if (tokens.idToken == null && tokens.accessToken == null) {
        throw const ServerException(
          'Token Google tidak tersedia. Coba ulangi atau gunakan Email & Kata Sandi.',
        );
      }
      final credential = GoogleAuthProvider.credential(
        idToken: tokens.idToken,
        accessToken: tokens.accessToken,
      );
      final userCred = await firebaseAuthService.signInWithCredential(
        credential,
      );
      if (userCred.user == null) {
        throw const ServerException(
          'Akun Google gagal masuk ke Firebase Auth.',
        );
      }
      return userCred.user!;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        throw const ServerException('Masuk dengan Google dibatalkan.');
      }
      throw const ServerException(
        'Google Sign-In memerlukan konfigurasi OAuth/SHA-1 Firebase atau Play Services. Gunakan Email & Kata Sandi di emulator lokal.',
      );
    } on FirebaseAuthException catch (e) {
      throw ServerException(_mapFirebaseError(e));
    } catch (e) {
      if (e is ServerException) rethrow;
      throw const ServerException(
        'Google Sign-In belum dapat digunakan di lingkungan ini. Silakan gunakan Email & Kata Sandi.',
      );
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    try {
      await firebaseAuthService.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw ServerException(_mapFirebaseError(e));
    } catch (e) {
      throw ServerException('Gagal mengirim email verifikasi: $e');
    }
  }

  @override
  Future<User?> reloadUser() async {
    try {
      return await firebaseAuthService.reloadAndGetCurrentUser();
    } on FirebaseAuthException catch (e) {
      throw ServerException(_mapFirebaseError(e));
    } catch (e) {
      throw ServerException('Gagal memeriksa status verifikasi email: $e');
    }
  }

  String _mapFirebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Email tidak terdaftar';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah';
      case 'email-already-in-use':
        return 'Email sudah digunakan oleh akun lain';
      case 'invalid-email':
        return 'Format email tidak valid';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter)';
      case 'user-disabled':
        return 'Akun pengguna ini telah dinonaktifkan';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Silakan tunggu beberapa saat.';
      case 'network-request-failed':
        return 'Koneksi ke server gagal. Periksa jaringan Anda.';
      default:
        return e.message ?? 'Terjadi kesalahan pada Firebase Auth';
    }
  }
}
