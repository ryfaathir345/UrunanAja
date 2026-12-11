import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/network/network_status_service.dart';
import 'package:urunanaja/core/theme/app_theme.dart';
import 'package:urunanaja/features/auth/domain/entities/user_entity.dart';
import 'package:urunanaja/features/auth/presentation/providers/auth_provider.dart';
import 'package:urunanaja/features/chores/domain/entities/chore_entity.dart';
import 'package:urunanaja/features/chores/domain/repositories/chore_repository.dart';
import 'package:urunanaja/features/chores/presentation/providers/chore_provider.dart';
import 'package:urunanaja/features/chores/presentation/screens/chores_screen.dart';
import 'package:urunanaja/features/household/domain/entities/household_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_member_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_role.dart';
import 'package:urunanaja/features/household/presentation/providers/household_provider.dart';

class _ConfigurableAuthNotifier extends AuthNotifier {
  final UserEntity _user;
  _ConfigurableAuthNotifier(this._user);

  @override
  FutureOr<UserEntity?> build() => _user;
}

class _FakeChoreRepository implements ChoreRepository {
  String? completedChoreId;
  List<String>? updatedTasks;
  List<ChoreEntity>? savedChores;

  final List<ChoreEntity> itemsToStream;

  _FakeChoreRepository({required this.itemsToStream});

  @override
  Stream<List<ChoreEntity>> watchWeeklyChores({
    required String householdId,
    required String weekKey,
  }) => Stream.value(itemsToStream);

  @override
  Future<void> markChoreCompleted({
    required String householdId,
    required String choreId,
    required String actorUid,
  }) async {
    completedChoreId = choreId;
  }

  @override
  Future<void> saveWeeklyChores({
    required String householdId,
    required String weekKey,
    required List<ChoreEntity> chores,
    required List<String> existingDocIdsToDelete,
  }) async {
    savedChores = chores;
  }

  @override
  Future<void> updateChoreTasks({
    required String householdId,
    required List<String> tasks,
  }) async {
    updatedTasks = tasks;
  }
}

void main() {
  final members = [
    HouseholdMemberEntity(
      uid: 'u_bima',
      displayName: 'Bima',
      role: HouseholdRole.coordinator,
      joinOrder: 1,
      joinedAt: DateTime(2026, 11, 1),
    ),
    HouseholdMemberEntity(
      uid: 'u_dinda',
      displayName: 'Dinda',
      role: HouseholdRole.member,
      joinOrder: 2,
      joinedAt: DateTime(2026, 11, 2),
    ),
    HouseholdMemberEntity(
      uid: 'u_rizky',
      displayName: 'Rizky',
      role: HouseholdRole.member,
      joinOrder: 3,
      joinedAt: DateTime(2026, 11, 3),
    ),
  ];

  final household = HouseholdEntity(
    id: 'kos_1',
    name: 'Kontrakan Melati 12',
    inviteCode: 'MLT8KQ',
    createdBy: 'u_bima',
    createdAt: DateTime(2026, 11, 1),
    members: members,
  );

  final sampleChores = [
    ChoreEntity(
      id: '2026-12-07_0',
      householdId: 'kos_1',
      weekKey: '2026-12-07',
      weekStart: DateTime.utc(2026, 12, 6, 17),
      slotIndex: 0,
      task: 'Cuci piring',
      assigneeUid: 'u_dinda',
      assigneeName: 'Dinda',
      status: ChoreStatus.belum,
    ),
    ChoreEntity(
      id: '2026-12-07_1',
      householdId: 'kos_1',
      weekKey: '2026-12-07',
      weekStart: DateTime.utc(2026, 12, 6, 17),
      slotIndex: 1,
      task: 'Sapu & pel',
      assigneeUid: 'u_bima',
      assigneeName: 'Bima',
      status: ChoreStatus.belum,
    ),
  ];

  const bimaUser = UserEntity(
    id: 'u_bima',
    email: 'bima@test.com',
    displayName: 'Bima',
    householdStatus: HouseholdStatus.hasHousehold,
    householdId: 'kos_1',
  );

  const dindaUser = UserEntity(
    id: 'u_dinda',
    email: 'dinda@test.com',
    displayName: 'Dinda',
    householdStatus: HouseholdStatus.hasHousehold,
    householdId: 'kos_1',
  );

  const rizkyUser = UserEntity(
    id: 'u_rizky',
    email: 'rizky@test.com',
    displayName: 'Rizky',
    householdStatus: HouseholdStatus.hasHousehold,
    householdId: 'kos_1',
  );

  Widget buildSubject({
    required UserEntity currentUser,
    required _FakeChoreRepository repo,
  }) {
    return ProviderScope(
      overrides: [
        authNotifierProvider.overrideWith(
          () => _ConfigurableAuthNotifier(currentUser),
        ),
        choreRepositoryProvider.overrideWithValue(repo),
        currentHouseholdStreamProvider('kos_1')
            .overrideWith((ref) => Stream.value(household)),
        currentHouseholdMembersStreamProvider('kos_1')
            .overrideWith((ref) => Stream.value(members)),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ChoresScreen(),
      ),
    );
  }

  group('ChoresScreen Widget Tests (P0-8 & DEC-021)', () {
    testWidgets('Anggota bertugas dapat menandai tugas piket selesai', (
      tester,
    ) async {
      final repo = _FakeChoreRepository(itemsToStream: sampleChores);
      await tester.pumpWidget(buildSubject(currentUser: dindaUser, repo: repo));
      await tester.pumpAndSettle();

      expect(find.text('PIKET HARI INI'), findsOneWidget);
      expect(find.text('Cuci piring'), findsNWidgets(2));

      await tester.tap(find.widgetWithText(FilledButton, 'Tandai Selesai'));
      await tester.pumpAndSettle();

      expect(find.text('Tandai Piket Selesai?'), findsOneWidget);
      await tester.tap(find.text('Ya, Selesai'));
      await tester.pumpAndSettle();

      expect(repo.completedChoreId, '2026-12-07_0');
    });

    testWidgets(
      'Anggota non-koordinator yang tidak bertugas tidak melihat aksi koordinator & tombol nonaktif',
      (tester) async {
        final repo = _FakeChoreRepository(itemsToStream: sampleChores);
        await tester.pumpWidget(
          buildSubject(currentUser: rizkyUser, repo: repo),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Kelola Daftar Tugas'), findsNothing);
        expect(find.byTooltip('Buat Ulang Rotasi'), findsNothing);

        final button = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Tandai Selesai'),
        );
        expect(button.onPressed, isNull);
      },
    );

    testWidgets(
      'Koordinator dapat menambah tugas kustom dinamis (DEC-021 / OPN-003 Opsi B)',
      (tester) async {
        final repo = _FakeChoreRepository(itemsToStream: sampleChores);
        await tester.pumpWidget(
          buildSubject(currentUser: bimaUser, repo: repo),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Kelola Daftar Tugas'));
        await tester.pumpAndSettle();

        expect(find.text('Kelola Daftar Tugas Piket'), findsOneWidget);

        await tester.ensureVisible(find.text('Tambah Tugas'));
        await tester.tap(find.text('Tambah Tugas'));
        await tester.pumpAndSettle();

        // Field ke-5 adalah field baru yang ditambahkan
        await tester.enterText(find.byType(TextField).last, 'Kuras bak mandi');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(repo.updatedTasks, isNotNull);
        expect(repo.updatedTasks, contains('Kuras bak mandi'));
        expect(repo.savedChores, isNotNull);
        expect(repo.savedChores!.length, 5);
      },
    );

    testWidgets(
      'Empty state menampilkan tombol Buat Jadwal Minggu Ini untuk koordinator',
      (tester) async {
        final repo = _FakeChoreRepository(itemsToStream: const []);
        await tester.pumpWidget(
          buildSubject(currentUser: bimaUser, repo: repo),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Jadwal piket minggu ini belum dibuat.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Buat Jadwal Minggu Ini'));
        await tester.pumpAndSettle();

        expect(repo.savedChores, isNotNull);
        expect(repo.savedChores!.length, 4);
      },
    );

    testWidgets(
      'Menampilkan banner Menunggu sinkron dan chip Menunggu Sinkron pada jadwal piket offline',
      (tester) async {
        final pendingChores = [
          ChoreEntity(
            id: '2026-12-07_0',
            householdId: 'kos_1',
            weekKey: '2026-12-07',
            weekStart: DateTime.utc(2026, 12, 6, 17),
            slotIndex: 0,
            task: 'Cuci piring',
            assigneeUid: 'u_dinda',
            assigneeName: 'Dinda',
            status: ChoreStatus.selesai,
            isFromCache: true,
            hasPendingWrites: true,
          ),
        ];
        final repo = _FakeChoreRepository(itemsToStream: pendingChores);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authNotifierProvider.overrideWith(
                () => _ConfigurableAuthNotifier(dindaUser),
              ),
              isOnlineProvider.overrideWith((ref) => Stream.value(false)),
              choreRepositoryProvider.overrideWithValue(repo),
              currentHouseholdStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(household)),
              currentHouseholdMembersStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(members)),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ChoresScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Menunggu sinkron'), findsOneWidget);
        expect(find.text('Menunggu Sinkron'), findsOneWidget);
      },
    );
  });
}
