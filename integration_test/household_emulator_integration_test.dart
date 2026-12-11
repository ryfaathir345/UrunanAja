// Integration Test: Firebase Household Management & Firestore Security Hardening
// Project: UrunanAja (com.urunanaja.app)
// Reference: Task 3.2-R (Firestore Security Hardening & Membership Authorization)
//
// Test suite ini dijalankan langsung pada Android Emulator dan berkomunikasi dengan
// Firebase Authentication Emulator (port 9099) dan Cloud Firestore Emulator (port 8080)
// menggunakan Flutter Firebase SDK resmi dan aturan keamanan ter-hardening (firestore.rules).
//
// Mencakup seluruh 15 skenario keamanan wajib + uji operasi paralel konkurensi.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:urunanaja/core/config/firebase_config.dart';
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/core/services/firebase/firebase_auth_service.dart';
import 'package:urunanaja/core/services/firebase/firestore_service.dart';
import 'package:urunanaja/features/household/data/datasources/household_remote_data_source.dart';
import 'package:urunanaja/features/household/data/repositories/household_repository_impl.dart';
import 'package:urunanaja/features/household/domain/entities/household_role.dart';
import 'package:urunanaja/features/household/domain/repositories/household_repository.dart';
import 'package:urunanaja/firebase_options.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FirebaseAuthService authService;
  late FirestoreService firestoreService;
  late HouseholdRepository householdRepository;

  setUpAll(() async {
    await FirebaseConfig.initialize();
    authService = FirebaseAuthServiceImpl();
    firestoreService = FirestoreServiceImpl();
    final dataSource = HouseholdRemoteDataSourceImpl(
      firestoreService: firestoreService,
      authService: authService,
    );
    householdRepository = HouseholdRepositoryImpl(remoteDataSource: dataSource);
  });

  group('Task 3.2-R2 — Firestore Security Rules & True Concurrency Integration Tests', () {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final user1Email = 'bima_$timestamp@urunanaja.app';
    final user2Email = 'dinda_$timestamp@urunanaja.app';
    final user3Email = 'stranger_$timestamp@urunanaja.app';
    const testPassword = 'Password123!';

    String? createdHouseholdId;
    String? createdInviteCode;
    String? user1Uid;
    String? user2Uid;
    String? user3Uid;

    testWidgets(
      'Skenario 1: Pembuat rumah membuat rumah dan membership coordinator secara sah -> ALLOW',
      (tester) async {
        // 1. Registrasi User 1 (Bima) via SDK
        final cred1 = await authService.createUserWithEmailAndPassword(
          email: user1Email,
          password: testPassword,
        );
        user1Uid = cred1.user!.uid;

        // 2. Buat rumah baru secara transaksional
        final household = await householdRepository.createHousehold(
          name: 'Kontrakan Gajayana 14',
          userDisplayName: 'Bima Prasetyo',
        );

        expect(household.id, isNotEmpty);
        expect(household.name, 'Kontrakan Gajayana 14');
        createdHouseholdId = household.id;
        createdInviteCode = household.inviteCode;

        // Role otomatis coordinator & joinOrder 1
        expect(household.members.isNotEmpty, isTrue);
        final coordinator = household.members.first;
        expect(coordinator.uid, user1Uid);
        expect(coordinator.role, HouseholdRole.coordinator);
        expect(coordinator.isCoordinator, isTrue);
        expect(coordinator.joinOrder, 1);
        expect(household.inviteCode.length, 6);

        // Verifikasi dokumen users/{uid} terupdate dengan householdId
        final userDoc = await firestoreService.usersCollection
            .doc(user1Uid)
            .get();
        expect(userDoc.data()?['householdId'], createdHouseholdId);

        // Verifikasi dokumen invites/{code} terbentuk dengan memberCount 1
        final inviteDoc = await firestoreService.invitesCollection
            .doc(createdInviteCode!)
            .get();
        expect(inviteDoc.exists, isTrue);
        expect(inviteDoc.data()?['householdId'], createdHouseholdId);
        expect(inviteDoc.data()?['memberCount'], 1);
      },
    );

    testWidgets(
      'Skenario 2: Pengguna biasa membuat membership coordinator untuk dirinya sendiri -> DENY',
      (tester) async {
        // Registrasi User 3 (pengguna asing / biasa)
        await authService.signOut();
        final cred3 = await authService.createUserWithEmailAndPassword(
          email: user3Email,
          password: testPassword,
        );
        user3Uid = cred3.user!.uid;

        // Mencoba menyuntikkan dokumen membership dengan role coordinator langsung ke Firestore
        expect(
          () => firestoreService
              .membersCollection(createdHouseholdId!)
              .doc(user3Uid!)
              .set({
                'uid': user3Uid!,
                'displayName': 'Hacker Coordinator',
                'role': 'coordinator',
                'joinOrder': 1,
                'joinedAt': FieldValue.serverTimestamp(),
              }),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    testWidgets(
      'Skenario 3: Pengguna membuat membership member tanpa kode undangan sah -> DENY',
      (tester) async {
        // User 3 mencoba langsung membuat dokumen member tanpa atomic update ke invite code
        expect(
          () => firestoreService
              .membersCollection(createdHouseholdId!)
              .doc(user3Uid!)
              .set({
                'uid': user3Uid!,
                'displayName': 'Penyusup Liar',
                'role': 'member',
                'joinOrder': 2,
                'joinedAt': FieldValue.serverTimestamp(),
              }),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    testWidgets(
      'Skenario 4: Pengguna bergabung dengan kode undangan valid -> ALLOW',
      (tester) async {
        // 1. Registrasi User 2 (Dinda)
        await authService.signOut();
        final cred2 = await authService.createUserWithEmailAndPassword(
          email: user2Email,
          password: testPassword,
        );
        user2Uid = cred2.user!.uid;

        // 2. Gabung menggunakan kode yang sah
        final joinedHousehold = await householdRepository.joinHousehold(
          inviteCode: createdInviteCode!,
          userDisplayName: 'Dinda Lestari',
        );

        expect(joinedHousehold.id, createdHouseholdId);
        expect(joinedHousehold.members.length, 2);

        // Verifikasi peran otomatis member dan joinOrder 2
        final member2 = joinedHousehold.getMember(user2Uid!);
        expect(member2, isNotNull);
        expect(member2!.role, HouseholdRole.member);
        expect(member2.isCoordinator, isFalse);
        expect(member2.joinOrder, 2);

        // Verifikasi profil user2 terupdate dengan householdId
        final userDoc = await firestoreService.usersCollection
            .doc(user2Uid)
            .get();
        expect(userDoc.data()?['householdId'], createdHouseholdId);

        // Verifikasi memberCount pada invite bertambah menjadi 2
        final inviteDoc = await firestoreService.invitesCollection
            .doc(createdInviteCode!)
            .get();
        expect(inviteDoc.data()?['memberCount'], 2);
      },
    );

    testWidgets(
      'Skenario 5: Pengguna mengubah role sendiri menjadi coordinator -> DENY',
      (tester) async {
        // User 2 (member biasa) mencoba meng-escalate role diri sendiri menjadi coordinator
        expect(
          () => firestoreService
              .membersCollection(createdHouseholdId!)
              .doc(user2Uid!)
              .update({'role': 'coordinator'}),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    testWidgets('Skenario 6: Pengguna mengubah role pengguna lain -> DENY', (
      tester,
    ) async {
      // Login kembali sebagai User 1 (coordinator)
      await authService.signOut();
      await authService.signInWithEmailAndPassword(
        email: user1Email,
        password: testPassword,
      );

      // Coordinator pun dilarang memanipulasi field role secara bebas di client (deny by default pada update)
      expect(
        () => firestoreService
            .membersCollection(createdHouseholdId!)
            .doc(user2Uid!)
            .update({'role': 'coordinator'}),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.code,
            'code',
            equals('permission-denied'),
          ),
        ),
      );
    });

    testWidgets(
      'Skenario 7: Pengguna mengubah householdId profil tanpa operasi join sah -> DENY',
      (tester) async {
        // Login kembali sebagai User 3 (orang asing tanpa rumah)
        await authService.signOut();
        await authService.signInWithEmailAndPassword(
          email: user3Email,
          password: testPassword,
        );

        // Mencoba menyuntikkan householdId langsung pada dokumen profil pengguna
        expect(
          () => firestoreService.usersCollection.doc(user3Uid!).set({
            'householdId': createdHouseholdId!,
          }, SetOptions(merge: true)),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    testWidgets(
      'Skenario 8: Pengguna mengubah memberCount secara langsung -> DENY',
      (tester) async {
        // User 3 mencoba mengubah counter memberCount langsung pada invites/{code}
        expect(
          () => firestoreService.invitesCollection
              .doc(createdInviteCode!)
              .update({'memberCount': 99}),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    testWidgets(
      'Skenario 9: Pengguna mengubah householdId pada invite -> DENY',
      (tester) async {
        // Mencoba membajak invite code dengan mengubah householdId tujuan
        expect(
          () => firestoreService.invitesCollection
              .doc(createdInviteCode!)
              .update({'householdId': 'stolen_household_id_999'}),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    testWidgets(
      'Skenario 10: Pengguna nonanggota membaca data privat rumah -> DENY',
      (tester) async {
        // User 3 (bukan anggota) mencoba membaca subkoleksi privat rumah
        expect(
          () => firestoreService
              .transactionsCollection(createdHouseholdId!)
              .get(),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );

        expect(
          () => firestoreService.debtsCollection(createdHouseholdId!).get(),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );

        expect(
          () => firestoreService.householdsCollection
              .doc(createdHouseholdId!)
              .get(),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    testWidgets(
      'Skenario 11: Pengguna nonanggota membaca daftar anggota -> DENY',
      (tester) async {
        // User 3 (bukan anggota) mencoba list seluruh anggota rumah
        expect(
          () => firestoreService.membersCollection(createdHouseholdId!).get(),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    testWidgets(
      'Skenario 12: Pengguna membaca kode undangan tertentu yang valid untuk join -> ALLOW',
      (tester) async {
        // User 3 membaca dokumen invites spesifik berdasarkan kode 6 karakter (get dokumen tunggal)
        final inviteDoc = await firestoreService.invitesCollection
            .doc(createdInviteCode!)
            .get();
        expect(inviteDoc.exists, isTrue);
        expect(inviteDoc.data()?['householdId'], createdHouseholdId);
        expect(inviteDoc.data()?['householdName'], 'Kontrakan Gajayana 14');
      },
    );

    testWidgets(
      'Skenario 13: Pengguna melakukan list seluruh dokumen invites -> DENY',
      (tester) async {
        // User mencoba melakukan query/list pada seluruh koleksi invites (mencegah enumerasi)
        expect(
          () => firestoreService.invitesCollection.get(),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    testWidgets('Skenario 14: Pengguna membuat membership ganda -> DENY', (
      tester,
    ) async {
      // Login kembali sebagai User 2 yang sudah terdaftar sebagai anggota
      await authService.signOut();
      await authService.signInWithEmailAndPassword(
        email: user2Email,
        password: testPassword,
      );

      // 1. Mencoba join ulang via repository -> Ditolak di layer domain/remote
      expect(
        () => householdRepository.joinHousehold(
          inviteCode: createdInviteCode!,
          userDisplayName: 'Dinda Dobel',
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            contains('sudah terdaftar sebagai anggota'),
          ),
        ),
      );

      // 2. Mencoba menulis langsung dokumen membership di Firestore -> Ditolak oleh Security Rules
      expect(
        () => firestoreService
            .membersCollection(createdHouseholdId!)
            .doc(user2Uid!)
            .set({
              'uid': user2Uid!,
              'displayName': 'Dinda Duplikat',
              'role': 'member',
              'joinOrder': 3,
              'joinedAt': FieldValue.serverTimestamp(),
            }),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.code,
            'code',
            equals('permission-denied'),
          ),
        ),
      );
    });

    testWidgets(
      'Skenario 15: Pengguna tidak terautentikasi membaca atau menulis data privat -> DENY',
      (tester) async {
        // Sign out total sehingga request.auth == null
        await authService.signOut();

        // Mencoba membaca rumah
        expect(
          () => firestoreService.householdsCollection
              .doc(createdHouseholdId!)
              .get(),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );

        // Mencoba membaca transaksi
        expect(
          () => firestoreService
              .transactionsCollection(createdHouseholdId!)
              .get(),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );

        // Mencoba membaca invites
        expect(
          () =>
              firestoreService.invitesCollection.doc(createdInviteCode!).get(),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );

        // Mencoba menulis data
        expect(
          () => firestoreService.usersCollection.doc('anonymous_uid').set({
            'displayName': 'Anonim',
          }),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    // =========================================================================
    // FIX A: Household Document Update Authorization & Delete Protection
    // =========================================================================

    testWidgets(
      'Skenario 16.1 (FIX A): Coordinator dapat mengubah field profil rumah yang diizinkan (name) -> ALLOW',
      (tester) async {
        // Login sebagai User 1 (Coordinator)
        await authService.signOut();
        await authService.signInWithEmailAndPassword(
          email: user1Email,
          password: testPassword,
        );

        // Ubah nama rumah secara sah
        await firestoreService.householdsCollection
            .doc(createdHouseholdId!)
            .update({'name': 'Kontrakan Gajayana 14 Baru'});

        final doc = await firestoreService.householdsCollection
            .doc(createdHouseholdId!)
            .get();
        expect(doc.data()?['name'], 'Kontrakan Gajayana 14 Baru');
      },
    );

    testWidgets(
      'Skenario 16.2 (FIX A): Coordinator tidak dapat mengubah createdBy -> DENY',
      (tester) async {
        // Coordinator mencoba mengubah pembuat rumah (createdBy)
        expect(
          () => firestoreService.householdsCollection
              .doc(createdHouseholdId!)
              .update({'createdBy': 'fake_coordinator_uid_999'}),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    testWidgets(
      'Skenario 16.3 (FIX A): Coordinator tidak dapat mengubah inviteCode -> DENY',
      (tester) async {
        // Coordinator mencoba memodifikasi kode undangan pada dokumen rumah
        expect(
          () => firestoreService.householdsCollection
              .doc(createdHouseholdId!)
              .update({'inviteCode': 'HACK99'}),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    testWidgets(
      'Skenario 16.4 (FIX A): Coordinator tidak dapat menyuntikkan field membership/security sembarangan -> DENY',
      (tester) async {
        // Coordinator mencoba menyuntikkan field di luar whitelist ['name', 'updatedAt']
        expect(
          () => firestoreService.householdsCollection
              .doc(createdHouseholdId!)
              .update({'memberCount': 99, 'role': 'superadmin'}),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    testWidgets(
      'Skenario 16.5 (FIX A): Coordinator tidak dapat menghapus rumah secara langsung -> DENY',
      (tester) async {
        // Coordinator mencoba menghapus dokumen rumah
        expect(
          () => firestoreService.householdsCollection
              .doc(createdHouseholdId!)
              .delete(),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    testWidgets(
      'Skenario 16.6 (FIX A): Member tidak dapat mengubah dokumen rumah -> DENY',
      (tester) async {
        // Login sebagai User 2 (Member biasa)
        await authService.signOut();
        await authService.signInWithEmailAndPassword(
          email: user2Email,
          password: testPassword,
        );

        // Member mencoba mengubah nama rumah
        expect(
          () => firestoreService.householdsCollection
              .doc(createdHouseholdId!)
              .update({'name': 'Rumah Dikuasai Member'}),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              equals('permission-denied'),
            ),
          ),
        );
      },
    );

    // =========================================================================
    // FIX B: True Concurrency Test (Multi-Client Contexts via Future.wait)
    // =========================================================================

    testWidgets(
      'Skenario 17 (FIX B): True Concurrency Test — Dua pengguna bergabung secara simultan via client context independen',
      (tester) async {
        final concTimestamp = DateTime.now().millisecondsSinceEpoch;

        // 1. Inisialisasi Client App A independen
        final appA = await Firebase.initializeApp(
          name: 'client_parallel_A_$concTimestamp',
          options: DefaultFirebaseOptions.currentPlatform,
        );
        final authA = FirebaseAuth.instanceFor(app: appA);
        final firestoreA = FirebaseFirestore.instanceFor(app: appA);
        await authA.useAuthEmulator(
          FirebaseConfig.emulatorHost,
          FirebaseConfig.authPort,
        );
        firestoreA.useFirestoreEmulator(
          FirebaseConfig.emulatorHost,
          FirebaseConfig.firestorePort,
        );

        // 2. Inisialisasi Client App B independen
        final appB = await Firebase.initializeApp(
          name: 'client_parallel_B_$concTimestamp',
          options: DefaultFirebaseOptions.currentPlatform,
        );
        final authB = FirebaseAuth.instanceFor(app: appB);
        final firestoreB = FirebaseFirestore.instanceFor(app: appB);
        await authB.useAuthEmulator(
          FirebaseConfig.emulatorHost,
          FirebaseConfig.authPort,
        );
        firestoreB.useFirestoreEmulator(
          FirebaseConfig.emulatorHost,
          FirebaseConfig.firestorePort,
        );

        try {
          // 3. Registrasi User A pada Client A
          final credA = await authA.createUserWithEmailAndPassword(
            email: 'paralel_a_$concTimestamp@urunanaja.app',
            password: testPassword,
          );
          final userAUid = credA.user!.uid;

          // 4. Registrasi User B pada Client B
          final credB = await authB.createUserWithEmailAndPassword(
            email: 'paralel_b_$concTimestamp@urunanaja.app',
            password: testPassword,
          );
          final userBUid = credB.user!.uid;

          // 5. Buat repository independen untuk masing-masing client context
          final repoA = HouseholdRepositoryImpl(
            remoteDataSource: HouseholdRemoteDataSourceImpl(
              firestoreService: FirestoreServiceImpl(firestore: firestoreA),
              authService: FirebaseAuthServiceImpl(auth: authA),
            ),
          );
          final repoB = HouseholdRepositoryImpl(
            remoteDataSource: HouseholdRemoteDataSourceImpl(
              firestoreService: FirestoreServiceImpl(firestore: firestoreB),
              authService: FirebaseAuthServiceImpl(auth: authB),
            ),
          );

          // 6. Jalankan operasi join secara paralel menggunakan Future.wait
          final parallelResults = await Future.wait([
            repoA.joinHousehold(
              inviteCode: createdInviteCode!,
              userDisplayName: 'Rian Paralel A',
            ),
            repoB.joinHousehold(
              inviteCode: createdInviteCode!,
              userDisplayName: 'Siti Paralel B',
            ),
          ]);

          // Verifikasi 1: Kedua pengguna berhasil bergabung ke rumah yang sama
          expect(parallelResults[0].id, createdHouseholdId);
          expect(parallelResults[1].id, createdHouseholdId);

          // Verifikasi 2: Total anggota bertambah tepat menjadi 4 (Bima, Dinda, User A, User B)
          final allMembers = await householdRepository.getMembers(
            createdHouseholdId!,
          );
          expect(allMembers.length, 4);

          // Verifikasi 3: Tidak ada UID duplikat
          final uids = allMembers.map((m) => m.uid).toSet();
          expect(uids.length, 4);
          expect(uids.contains(userAUid), isTrue);
          expect(uids.contains(userBUid), isTrue);

          // Verifikasi 4: memberCount pada invite sama dengan jumlah anggota aktual
          final inviteDoc = await firestoreService.invitesCollection
              .doc(createdInviteCode!)
              .get();
          expect(inviteDoc.data()?['memberCount'], 4);

          // Verifikasi 5: joinOrder unik dan membentuk urutan berurutan tanpa lubang
          final joinOrders = allMembers.map((m) => m.joinOrder).toList()
            ..sort();
          expect(joinOrders, equals([1, 2, 3, 4]));

          // Verifikasi 6: Tidak ada dua pengguna dengan joinOrder yang sama
          expect(allMembers.map((m) => m.joinOrder).toSet().length, 4);

          // Verifikasi 7: Profil menunjuk ke household yang sama dan konsisten dengan membership
          final userADoc = await firestoreA
              .collection('users')
              .doc(userAUid)
              .get();
          final userBDoc = await firestoreB
              .collection('users')
              .doc(userBUid)
              .get();
          expect(userADoc.data()?['householdId'], createdHouseholdId);
          expect(userBDoc.data()?['householdId'], createdHouseholdId);

          final memberA = allMembers.firstWhere((m) => m.uid == userAUid);
          final memberB = allMembers.firstWhere((m) => m.uid == userBUid);
          expect(memberA.role, HouseholdRole.member);
          expect(memberB.role, HouseholdRole.member);
          expect(memberA.joinOrder != memberB.joinOrder, isTrue);
        } finally {
          // Bersihkan secondary apps
          await appA.delete();
          await appB.delete();
        }
      },
    );
  });
}
