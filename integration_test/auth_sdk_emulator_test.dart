import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:urunanaja/core/config/firebase_config.dart';
import 'package:urunanaja/core/services/firebase/firebase_auth_service.dart';
import 'package:urunanaja/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:urunanaja/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:urunanaja/features/auth/domain/entities/user_entity.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FirebaseAuthService authService;
  late AuthRepositoryImpl authRepository;

  setUpAll(() async {
    await FirebaseConfig.initialize();
    authService = FirebaseAuthServiceImpl();
    final dataSource = AuthRemoteDataSourceImpl(
      firebaseAuthService: authService,
    );
    authRepository = AuthRepositoryImpl(remoteDataSource: dataSource);
  });

  group(
    'Task 3.1 Verification Gate — Firebase Auth Flutter SDK Integration Tests',
    () {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final testEmail = 'sdk_user_$timestamp@urunanaja.app';
      const testPassword = 'Password123!';

      testWidgets('1. Registrasi melalui Firebase Auth Flutter SDK', (
        tester,
      ) async {
        // Pastikan awalnya belum ada sesi
        await authService.signOut();
        expect(authService.currentUser, isNull);

        final userEntity = await authRepository.registerWithEmailAndPassword(
          name: 'Bima SDK Test',
          email: testEmail,
          password: testPassword,
        );

        // Verifikasi user terbentuk via SDK
        expect(userEntity.email, testEmail);
        expect(userEntity.id, isNotEmpty);

        // Verifikasi TIDAK ADA asumsi hardcoded household
        expect(userEntity.householdStatus, HouseholdStatus.unknown);
        expect(userEntity.hasHousehold, isFalse);
        expect(userEntity.householdId, isNull);

        // Verifikasi currentUser pada Firebase Auth SDK
        expect(authService.currentUser, isNotNull);
        expect(authService.currentUser!.email, testEmail);
      });

      testWidgets(
        '2. authStateChanges() mengeluarkan user setelah login & signOut() mengeluarkan null',
        (tester) async {
          final user = authService.currentUser;
          expect(user, isNotNull);

          // Dengarkan authStateChanges stream dari SDK
          final streamFuture = authService.authStateChanges.first;
          final emittedUser = await streamFuture;
          expect(emittedUser, isNotNull);
          expect(emittedUser!.email, testEmail);

          // signOut() membuat authStateChanges() mengeluarkan null
          await authRepository.signOut();
          expect(authService.currentUser, isNull);
          expect(authRepository.currentUser, isNull);

          final postSignOutUser = await authService.authStateChanges.first;
          expect(postSignOutUser, isNull);
        },
      );

      testWidgets('3. Login melalui Firebase Auth Flutter SDK', (tester) async {
        expect(authService.currentUser, isNull);

        final userEntity = await authRepository.signInWithEmailAndPassword(
          email: testEmail,
          password: testPassword,
        );

        expect(userEntity.email, testEmail);
        expect(userEntity.id, isNotEmpty);
        expect(userEntity.householdStatus, HouseholdStatus.unknown);
        expect(userEntity.hasHousehold, isFalse);
        expect(userEntity.householdId, isNull);

        expect(authService.currentUser, isNotNull);
      });

      testWidgets(
        '4. Pemulihan sesi dan pengambilan ID Token via Firebase Auth SDK',
        (tester) async {
          // Pastikan user masih login
          expect(authService.currentUser, isNotNull);

          // Ambil ID Token JWT resmi melalui SDK
          final token = await authService.getIdToken(true);
          expect(token, isNotNull);
          expect(token!.length, greaterThan(20));

          // Verifikasi repository currentUser mengembalikan sesi yang sama
          final currentEntity = authRepository.currentUser;
          expect(currentEntity, isNotNull);
          expect(currentEntity!.email, testEmail);
          expect(currentEntity.householdStatus, HouseholdStatus.unknown);

          // Bersihkan sesi
          await authRepository.signOut();
          expect(authService.currentUser, isNull);
        },
      );
    },
  );
}
