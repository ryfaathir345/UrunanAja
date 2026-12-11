import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

abstract class GoogleAuthClient {
  Future<({String? idToken, String? accessToken})> signIn();
  Future<void> signOut();
}

class GoogleAuthClientImpl implements GoogleAuthClient {
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize();
    _initialized = true;
  }

  @override
  Future<({String? idToken, String? accessToken})> signIn() async {
    await _ensureInitialized();
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    String? accessToken;
    try {
      final authz = await account.authorizationClient.authorizationForScopes(
        const ['email', 'profile'],
      );
      accessToken = authz?.accessToken;
    } catch (_) {
      // Tetap lanjut menggunakan idToken bila scope accessToken tidak tersedia
    }
    return (idToken: idToken, accessToken: accessToken);
  }

  @override
  Future<void> signOut() async {
    try {
      await _ensureInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Abaikan bila Google Sign-In belum pernah dipakai
    }
  }
}

abstract class FirebaseAuthService {
  Stream<User?> get authStateChanges;
  User? get currentUser;
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  });
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  });
  Future<UserCredential> signInWithCredential(AuthCredential credential);
  Future<void> sendEmailVerification();
  Future<User?> reloadAndGetCurrentUser();
  Future<void> signOut();
  Future<String?> getIdToken([bool forceRefresh = false]);
  Future<void> updateDisplayName(String displayName);
}

class FirebaseAuthServiceImpl implements FirebaseAuthService {
  final FirebaseAuth _auth;

  FirebaseAuthServiceImpl({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  @override
  User? get currentUser => _auth.currentUser;

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    return _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) {
    return _auth.signInWithCredential(credential);
  }

  @override
  Future<void> sendEmailVerification() async {
    await _auth.currentUser?.sendEmailVerification();
  }

  @override
  Future<User?> reloadAndGetCurrentUser() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser;
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async {
    return _auth.currentUser?.getIdToken(forceRefresh);
  }

  @override
  Future<void> updateDisplayName(String displayName) async {
    await _auth.currentUser?.updateDisplayName(displayName);
  }
}
