import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:urunanaja/core/errors/exceptions.dart';
import 'package:urunanaja/core/services/firebase/firebase_auth_service.dart';
import 'package:urunanaja/core/services/firebase/firebase_messaging_service.dart';
import 'package:urunanaja/features/auth/data/datasources/auth_remote_data_source.dart';

class _FakeUser implements fb.User {
  @override
  final String uid;
  @override
  final String? email;
  @override
  final String? displayName;
  @override
  final bool emailVerified;

  _FakeUser({
    required this.uid,
    this.email,
    this.displayName,
    this.emailVerified = false,
  });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUserCredential implements fb.UserCredential {
  @override
  final fb.User? user;
  _FakeUserCredential(this.user);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFirebaseAuthService implements FirebaseAuthService {
  fb.User? _currentUser;
  bool sendEmailVerificationCalled = false;
  bool signInWithCredentialCalled = false;

  @override
  Stream<fb.User?> get authStateChanges => Stream.value(_currentUser);

  @override
  fb.User? get currentUser => _currentUser;

  @override
  Future<fb.UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    _currentUser = _FakeUser(uid: 'u_new', email: email, emailVerified: false);
    return _FakeUserCredential(_currentUser);
  }

  @override
  Future<void> sendEmailVerification() async {
    sendEmailVerificationCalled = true;
  }

  @override
  Future<fb.User?> reloadAndGetCurrentUser() async {
    if (_currentUser != null) {
      _currentUser = _FakeUser(
        uid: _currentUser!.uid,
        email: _currentUser!.email,
        displayName: _currentUser!.displayName,
        emailVerified: true,
      );
    }
    return _currentUser;
  }

  @override
  Future<fb.UserCredential> signInWithCredential(
    fb.AuthCredential credential,
  ) async {
    signInWithCredentialCalled = true;
    _currentUser = _FakeUser(
      uid: 'u_google',
      email: 'google@urunanaja.app',
      displayName: 'Google User',
      emailVerified: true,
    );
    return _FakeUserCredential(_currentUser);
  }

  @override
  Future<fb.UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    _currentUser = _FakeUser(uid: 'u_email', email: email, emailVerified: true);
    return _FakeUserCredential(_currentUser);
  }

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async => 'token';

  @override
  Future<void> signOut() async {
    _currentUser = null;
  }

  @override
  Future<void> updateDisplayName(String displayName) async {}
}

class _FakeGoogleAuthClient implements GoogleAuthClient {
  bool shouldCancel = false;
  bool shouldFailConfig = false;
  bool signOutCalled = false;

  @override
  Future<({String? idToken, String? accessToken})> signIn() async {
    if (shouldCancel) {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
      );
    }
    if (shouldFailConfig) {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.clientConfigurationError,
      );
    }
    return (idToken: 'fake-id-token', accessToken: 'fake-access-token');
  }

  @override
  Future<void> signOut() async {
    signOutCalled = true;
  }
}

void main() {
  group(
    'AuthRemoteDataSourceImpl — Google Sign-In & Verifikasi Email (Blok A3)',
    () {
      test(
        'Positif: Google Sign-In dengan token valid masuk ke Firebase Auth',
        () async {
          final authService = _FakeFirebaseAuthService();
          final googleClient = _FakeGoogleAuthClient();
          final dataSource = AuthRemoteDataSourceImpl(
            firebaseAuthService: authService,
            googleAuthClient: googleClient,
          );

          final user = await dataSource.signInWithGoogle();
          expect(authService.signInWithCredentialCalled, isTrue);
          expect(user.uid, 'u_google');
          expect(user.emailVerified, isTrue);
        },
      );

      test(
        'Negatif: Google Sign-In dibatalkan pengguna -> pesan ramah',
        () async {
          final authService = _FakeFirebaseAuthService();
          final googleClient = _FakeGoogleAuthClient()..shouldCancel = true;
          final dataSource = AuthRemoteDataSourceImpl(
            firebaseAuthService: authService,
            googleAuthClient: googleClient,
          );

          expect(
            () => dataSource.signInWithGoogle(),
            throwsA(
              isA<ServerException>().having(
                (e) => e.message,
                'message',
                contains('dibatalkan'),
              ),
            ),
          );
        },
      );

      test(
        'Negatif: Google Sign-In belum terkonfigurasi OAuth -> pesan ramah',
        () async {
          final authService = _FakeFirebaseAuthService();
          final googleClient = _FakeGoogleAuthClient()..shouldFailConfig = true;
          final dataSource = AuthRemoteDataSourceImpl(
            firebaseAuthService: authService,
            googleAuthClient: googleClient,
          );

          expect(
            () => dataSource.signInWithGoogle(),
            throwsA(
              isA<ServerException>().having(
                (e) => e.message,
                'message',
                contains('konfigurasi OAuth'),
              ),
            ),
          );
        },
      );

      test('Positif (DEC-022): Registrasi mengirim link verifikasi email & reload mendeteksi terverifikasi', () async {
        final authService = _FakeFirebaseAuthService();
        final dataSource = AuthRemoteDataSourceImpl(
          firebaseAuthService: authService,
          googleAuthClient: _FakeGoogleAuthClient(),
        );

        final registered = await dataSource.registerWithEmailAndPassword(
          name: 'Dinda',
          email: 'dinda@urunanaja.app',
          password: 'Password123!',
        );
        expect(authService.sendEmailVerificationCalled, isTrue);
        expect(registered.emailVerified, isFalse);

        final reloaded = await dataSource.reloadUser();
        expect(reloaded?.emailVerified, isTrue);
      });
    },
  );

  group('FirebaseMessagingServiceImpl — Deep-link txId Extractor (P0-7)', () {
    test('Mengekstrak txId atau transactionId dari payload FCM', () {
      expect(
        FirebaseMessagingServiceImpl.extractTransactionId({'txId': 'tx_100'}),
        'tx_100',
      );
      expect(
        FirebaseMessagingServiceImpl.extractTransactionId({
          'transactionId': 'tx_200',
        }),
        'tx_200',
      );
      expect(
        FirebaseMessagingServiceImpl.extractTransactionId({'txId': '   '}),
        isNull,
      );
      expect(FirebaseMessagingServiceImpl.extractTransactionId({}), isNull);
    });
  });
}
