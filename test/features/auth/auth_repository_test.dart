import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:urunanaja/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:urunanaja/features/auth/domain/entities/user_entity.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

class FakeUser implements fb.User {
  @override
  final String uid;
  @override
  final String? email;
  @override
  final String? displayName;
  @override
  final String? photoURL;
  @override
  final bool emailVerified;

  FakeUser({
    required this.uid,
    this.email,
    this.displayName,
    this.photoURL,
    this.emailVerified = true,
  });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  fb.User? mockUser;
  bool throwWrongPassword = false;
  bool throwUserNotFound = false;
  bool throwEmailAlreadyInUse = false;
  bool throwNetworkError = false;

  @override
  Stream<fb.User?> get authStateChanges => Stream.value(mockUser);

  @override
  fb.User? get currentUser => mockUser;

  @override
  Future<fb.User> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (throwNetworkError) {
      throw fb.FirebaseAuthException(
        code: 'network-request-failed',
        message: 'Koneksi ke server gagal. Periksa jaringan Anda.',
      );
    }
    if (throwUserNotFound) {
      throw fb.FirebaseAuthException(
        code: 'user-not-found',
        message: 'Email tidak terdaftar',
      );
    }
    if (throwWrongPassword) {
      throw fb.FirebaseAuthException(
        code: 'wrong-password',
        message: 'Email atau kata sandi salah',
      );
    }
    mockUser = FakeUser(
      uid: 'user_123',
      email: email,
      displayName: 'Bima Test',
    );
    return mockUser!;
  }

  @override
  Future<fb.User> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    if (throwNetworkError) {
      throw fb.FirebaseAuthException(
        code: 'network-request-failed',
        message: 'Koneksi ke server gagal. Periksa jaringan Anda.',
      );
    }
    if (throwEmailAlreadyInUse) {
      throw fb.FirebaseAuthException(
        code: 'email-already-in-use',
        message: 'Email sudah digunakan oleh akun lain',
      );
    }
    mockUser = FakeUser(uid: 'new_user_123', email: email, displayName: name);
    return mockUser!;
  }

  @override
  Future<fb.User> signInWithGoogle() async {
    // Skenario Google Sign-In dibatalkan / belum dikonfigurasi
    throw const AuthFailure(
      'Google Sign-In belum dikonfigurasi untuk lingkungan lokal emulator',
    );
  }

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<fb.User?> reloadUser() async => mockUser;

  @override
  Future<void> signOut() async {
    mockUser = null;
  }
}

void main() {
  late FakeAuthRemoteDataSource dataSource;
  late AuthRepositoryImpl repository;

  setUp(() {
    dataSource = FakeAuthRemoteDataSource();
    repository = AuthRepositoryImpl(remoteDataSource: dataSource);
  });

  group('AuthRepository Unit Tests (13 Skenario Wajib)', () {
    test('1. Login dengan kredensial valid -> Berhasil mengembalikan UserEntity dengan status household unknown', () async {
      final user = await repository.signInWithEmailAndPassword(
        email: 'bima@test.com',
        password: 'password123',
      );

      expect(user.id, 'user_123');
      expect(user.email, 'bima@test.com');
      expect(user.displayName, 'Bima Test');
      // Temuan 1: Status household belum diketahui (unknown) dan tidak diasumsikan true
      expect(user.householdStatus, HouseholdStatus.unknown);
      expect(user.hasHousehold, isFalse);
      expect(user.householdId, isNull);
    });

    test(
      '2. Login dengan password salah -> Ditolak dengan AuthFailure',
      () async {
        dataSource.throwWrongPassword = true;

        expect(
          () => repository.signInWithEmailAndPassword(
            email: 'bima@test.com',
            password: 'wrongpassword',
          ),
          throwsA(
            isA<AuthFailure>().having(
              (e) => e.message,
              'message',
              contains('Email atau kata sandi salah'),
            ),
          ),
        );
      },
    );

    test(
      '3. Login dengan email tidak terdaftar -> Ditolak dengan AuthFailure',
      () async {
        dataSource.throwUserNotFound = true;

        expect(
          () => repository.signInWithEmailAndPassword(
            email: 'notfound@test.com',
            password: 'password123',
          ),
          throwsA(
            isA<AuthFailure>().having(
              (e) => e.message,
              'message',
              contains('Email tidak terdaftar'),
            ),
          ),
        );
      },
    );

    test('4. Registrasi valid -> Akun berhasil dibuat', () async {
      final user = await repository.registerWithEmailAndPassword(
        name: 'Dinda Lestari',
        email: 'dinda@test.com',
        password: 'password123',
      );

      expect(user.id, 'new_user_123');
      expect(user.email, 'dinda@test.com');
      expect(user.displayName, 'Dinda Lestari');
    });

    test(
      '5. Registrasi dengan email duplikat -> Ditolak dengan AuthFailure',
      () async {
        dataSource.throwEmailAlreadyInUse = true;

        expect(
          () => repository.registerWithEmailAndPassword(
            name: 'Dinda',
            email: 'dinda@test.com',
            password: 'password123',
          ),
          throwsA(
            isA<AuthFailure>().having(
              (e) => e.message,
              'message',
              contains('Email sudah digunakan oleh akun lain'),
            ),
          ),
        );
      },
    );

    test('6. Logout berhasil -> currentUser menjadi null', () async {
      dataSource.mockUser = FakeUser(
        uid: 'user_123',
        email: 'bima@test.com',
        displayName: 'Bima',
      );
      expect(repository.currentUser, isNotNull);

      await repository.signOut();
      expect(repository.currentUser, isNull);
    });

    test(
      '7. Auth Emulator / Network offline -> Error ditangani tidak crash',
      () async {
        dataSource.throwNetworkError = true;

        expect(
          () => repository.signInWithEmailAndPassword(
            email: 'bima@test.com',
            password: 'password123',
          ),
          throwsA(
            isA<AuthFailure>().having(
              (e) => e.message,
              'message',
              contains('Koneksi ke server gagal'),
            ),
          ),
        );
      },
    );

    test(
      '8. Google Sign-In dibatalkan / tidak terkonfigurasi -> Ditolak rapi',
      () async {
        expect(
          () => repository.signInWithGoogle(),
          throwsA(isA<AuthFailure>()),
        );
      },
    );

    test(
      '9. Status autentikasi dipulihkan via authStateChanges stream',
      () async {
        dataSource.mockUser = FakeUser(
          uid: 'user_123',
          email: 'bima@test.com',
          displayName: 'Bima',
        );

        final streamUser = await repository.authStateChanges.first;
        expect(streamUser, isNotNull);
        expect(streamUser!.id, 'user_123');
      },
    );
  });
}
