import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/app/app.dart';
import 'package:urunanaja/features/auth/domain/entities/user_entity.dart';
import 'package:urunanaja/features/auth/presentation/providers/auth_provider.dart';
import 'package:urunanaja/features/chores/domain/entities/chore_entity.dart';
import 'package:urunanaja/features/chores/domain/repositories/chore_repository.dart';
import 'package:urunanaja/features/chores/presentation/providers/chore_provider.dart';
import 'package:urunanaja/features/chores/presentation/screens/chores_screen.dart';
import 'package:urunanaja/features/expenses/presentation/screens/home_screen.dart';
import 'package:urunanaja/features/expenses/presentation/screens/new_expense_screen.dart';
import 'package:urunanaja/features/profile/presentation/screens/profile_screen.dart';
import 'package:urunanaja/features/reports/presentation/screens/reports_screen.dart';

class FakeAuthenticatedNotifier extends AuthNotifier {
  @override
  FutureOr<UserEntity?> build() {
    return const UserEntity(
      id: 'test_user_id',
      email: 'bima@test.com',
      displayName: 'Bima Prasetyo',
      householdStatus: HouseholdStatus.hasHousehold,
      householdId: 'kos_gracia_2',
    );
  }
}

class FakeUserWithoutHouseholdNotifier extends AuthNotifier {
  @override
  FutureOr<UserEntity?> build() {
    return const UserEntity(
      id: 'new_user_no_household',
      email: 'newbie@test.com',
      displayName: 'New Member',
      householdStatus: HouseholdStatus.noHousehold,
      householdId: null,
    );
  }
}

class FakeChoreRepository implements ChoreRepository {
  @override
  Stream<List<ChoreEntity>> watchWeeklyChores({
    required String householdId,
    required String weekKey,
  }) => Stream.value([
    ChoreEntity(
      id: '${weekKey}_0',
      householdId: householdId,
      weekKey: weekKey,
      weekStart: DateTime.utc(2026, 12, 6, 17),
      slotIndex: 0,
      task: 'Sapu & pel',
      assigneeUid: 'test_user_id',
      assigneeName: 'Bima Prasetyo',
      status: ChoreStatus.belum,
    ),
  ]);

  @override
  Future<void> markChoreCompleted({
    required String householdId,
    required String choreId,
    required String actorUid,
  }) async {}

  @override
  Future<void> saveWeeklyChores({
    required String householdId,
    required String weekKey,
    required List<ChoreEntity> chores,
    required List<String> existingDocIdsToDelete,
  }) async {}

  @override
  Future<void> updateChoreTasks({
    required String householdId,
    required List<String> tasks,
  }) async {}
}

void main() {
  Widget createWidgetUnderTest() {
    return ProviderScope(
      overrides: [
        authNotifierProvider.overrideWith(FakeAuthenticatedNotifier.new),
        choreRepositoryProvider.overrideWithValue(FakeChoreRepository()),
      ],
      child: const UrunanAjaApp(),
    );
  }

  group('Task 2.2 — App Shell & Navigation Tests (Authenticated)', () {
    testWidgets('1. Displays 4 navigation destinations and FAB Catat', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Verify 4 bottom navigation tabs exist
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Piket'), findsOneWidget);
      expect(find.text('Laporan'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);

      // Verify FAB Catat Pengeluaran exists with icon and tooltip
      final fab = find.byType(FloatingActionButton);
      expect(fab, findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.byTooltip('Catat Pengeluaran'), findsOneWidget);

      // Verify Home Screen initially displayed
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Kost Gracia 2'), findsOneWidget);
      expect(find.text('TOTAL UTANG SAYA'), findsOneWidget);
    });

    testWidgets('2. Tab switching between 4 destinations preserves state', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Initial tab is Beranda
      expect(find.byType(HomeScreen), findsOneWidget);

      // Tap Piket tab
      await tester.tap(find.text('Piket'));
      await tester.pumpAndSettle();
      expect(find.byType(ChoresScreen), findsOneWidget);
      expect(find.text('Jadwal Piket'), findsOneWidget);
      expect(find.text('PIKET HARI INI'), findsOneWidget);

      // Tap Laporan tab
      await tester.tap(find.text('Laporan'));
      await tester.pumpAndSettle();
      expect(find.byType(ReportsScreen), findsOneWidget);
      expect(find.text('Laporan & Riwayat'), findsOneWidget);
      expect(find.text('TOTAL PENGELUARAN BULAN INI'), findsOneWidget);

      // Tap Profil tab
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Bima Prasetyo'), findsOneWidget);
      expect(find.text('Grup Kontrakan'), findsOneWidget);

      // Return to Beranda tab
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('3. FAB Catat opens NewExpenseScreen and back button pops', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Tap FAB Catat
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // Verify Catat Pengeluaran screen displayed
      expect(find.byType(NewExpenseScreen), findsOneWidget);
      expect(find.text('Catat Pengeluaran'), findsOneWidget);
      expect(find.text('Nominal Pengeluaran (Rp)'), findsOneWidget);
      expect(find.text('Keperluan / Nama Belanja'), findsOneWidget);
      expect(find.text('Kategori Pengeluaran'), findsOneWidget);
      expect(find.text('Simpan Transaksi'), findsOneWidget);

      // Tap back button
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // Verify returned to HomeScreen
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(NewExpenseScreen), findsNothing);
    });

    testWidgets('4. Quick action "Lihat Semua" navigates to Reports/History', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Tap "Lihat Semua" button on HomeScreen
      await tester.tap(find.text('Lihat Semua'));
      await tester.pumpAndSettle();

      // Verify ReportsScreen displayed with transaction history
      expect(find.byType(ReportsScreen), findsOneWidget);
      expect(find.text('Riwayat Transaksi (P0-9)'), findsOneWidget);
    });

    testWidgets(
      '5. User without household (noHousehold or unknown) is redirected to Household Setup screen and NOT Home',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authNotifierProvider.overrideWith(
                FakeUserWithoutHouseholdNotifier.new,
              ),
            ],
            child: const UrunanAjaApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Should be redirected to Setup Rumah, not Beranda
        expect(find.text('Setup Rumah'), findsOneWidget);
        expect(find.text('Satu langkah lagi'), findsOneWidget);
        expect(find.text('Buat rumah baru'), findsOneWidget);
        expect(find.byType(HomeScreen), findsNothing);
      },
    );
  });
}
