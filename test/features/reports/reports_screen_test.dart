import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/network/network_status_service.dart';
import 'package:urunanaja/core/theme/app_theme.dart';
import 'package:urunanaja/features/auth/domain/entities/user_entity.dart';
import 'package:urunanaja/features/auth/presentation/providers/auth_provider.dart';
import 'package:urunanaja/features/expenses/domain/entities/debt_entity.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_category.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_entity.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_participant.dart';
import 'package:urunanaja/features/expenses/domain/entities/split_mode.dart';
import 'package:urunanaja/features/expenses/presentation/providers/expense_provider.dart';
import 'package:urunanaja/features/household/domain/entities/household_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_member_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_role.dart';
import 'package:urunanaja/features/household/presentation/providers/household_provider.dart';
import 'package:urunanaja/features/reports/data/report_export_service.dart';
import 'package:urunanaja/features/reports/presentation/screens/reports_screen.dart';

class _FakeReportExportSharer implements ReportExportSharer {
  String? lastFileName;
  String? lastMimeType;
  Uint8List? lastBytes;

  @override
  Future<void> shareBytes({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required String subject,
  }) async {
    lastBytes = bytes;
    lastFileName = fileName;
    lastMimeType = mimeType;
  }
}

class _FakeAuthNotifier extends AuthNotifier {
  @override
  FutureOr<UserEntity?> build() {
    return const UserEntity(
      id: 'u_bima',
      email: 'bima@test.com',
      displayName: 'Bima',
      householdStatus: HouseholdStatus.hasHousehold,
      householdId: 'kos_1',
    );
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
  ];

  List<ExpenseEntity> buildExpenses(int count) {
    return List.generate(count, (i) {
      final isEven = i.isEven;
      return ExpenseEntity(
        id: 'tx_$i',
        householdId: 'kos_1',
        title: 'Pengeluaran #$i',
        amountTotal: 20000,
        category: isEven ? ExpenseCategory.makanan : ExpenseCategory.kebersihan,
        payerUid: isEven ? 'u_bima' : 'u_dinda',
        splitMode: SplitMode.equal,
        participants: [
          ExpenseParticipant(
            uid: isEven ? 'u_bima' : 'u_dinda',
            displayName: isEven ? 'Bima' : 'Dinda',
            share: 10000,
          ),
          ExpenseParticipant(
            uid: isEven ? 'u_dinda' : 'u_bima',
            displayName: isEven ? 'Dinda' : 'Bima',
            share: 10000,
          ),
        ],
        participantUids: const ['u_bima', 'u_dinda'],
        createdBy: 'u_bima',
        createdAt: DateTime(2026, 12, 10).subtract(Duration(hours: i)),
      );
    });
  }

  Widget buildSubject(List<ExpenseEntity> expenses, List<DebtEntity> debts) {
    return ProviderScope(
      overrides: [
        authNotifierProvider.overrideWith(_FakeAuthNotifier.new),
        householdExpensesStreamProvider('kos_1')
            .overrideWith((ref) => Stream.value(expenses)),
        householdDebtsStreamProvider('kos_1')
            .overrideWith((ref) => Stream.value(debts)),
        currentHouseholdMembersStreamProvider('kos_1')
            .overrideWith((ref) => Stream.value(members)),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ReportsScreen(),
      ),
    );
  }

  group('ReportsScreen Widget Tests (P0-9)', () {
    testWidgets(
      'Filter kategori & pembayar menyaring daftar dan menampilkan chip aktif',
      (tester) async {
        final expenses = buildExpenses(4);
        await tester.pumpWidget(buildSubject(expenses, const []));
        await tester.pumpAndSettle();

        expect(find.text('Pengeluaran #0'), findsOneWidget);
        expect(find.text('Pengeluaran #1'), findsOneWidget);

        final foodChip = find.widgetWithText(ChoiceChip, 'Makanan');
        await tester.ensureVisible(foodChip);
        await tester.tap(foodChip);
        await tester.pumpAndSettle();

        expect(find.text('Pengeluaran #0'), findsOneWidget);
        expect(find.text('Pengeluaran #1'), findsNothing);
        expect(find.text('Kategori: Makanan'), findsOneWidget);

        final resetBtn = find.text('Reset Semua');
        await tester.ensureVisible(resetBtn);
        await tester.tap(resetBtn);
        await tester.pumpAndSettle();

        expect(find.text('Pengeluaran #1'), findsOneWidget);

        // Filter berdasarkan pembayar Dinda
        await tester.ensureVisible(
          find.byType(DropdownButtonFormField<String>),
        );
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dinda').last);
        await tester.pumpAndSettle();

        expect(find.text('Pengeluaran #0'), findsNothing);
        expect(find.text('Pengeluaran #1'), findsOneWidget);
        expect(find.text('Pembayar: Dinda'), findsOneWidget);
      },
    );

    testWidgets('Pagination 20 item & tombol Muat Lebih Banyak berfungsi', (
      tester,
    ) async {
      final expenses = buildExpenses(25);
      await tester.pumpWidget(buildSubject(expenses, const []));
      await tester.pumpAndSettle();

      expect(find.text('Pengeluaran #0'), findsOneWidget);
      expect(find.text('Pengeluaran #19'), findsOneWidget);
      expect(find.text('Pengeluaran #24'), findsNothing);
      expect(find.text('Muat Lebih Banyak (5 tersisa)'), findsOneWidget);

      await tester.ensureVisible(find.text('Muat Lebih Banyak (5 tersisa)'));
      await tester.tap(find.text('Muat Lebih Banyak (5 tersisa)'));
      await tester.pumpAndSettle();

      expect(find.text('Pengeluaran #24'), findsOneWidget);
      expect(find.text('Muat Lebih Banyak (5 tersisa)'), findsNothing);
    });

    testWidgets(
      'Menampilkan banner "Data terakhir disinkron" saat perangkat offline',
      (tester) async {
        final expenses = buildExpenses(2);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authNotifierProvider.overrideWith(_FakeAuthNotifier.new),
              isOnlineProvider.overrideWith((ref) => Stream.value(false)),
              householdExpensesStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(expenses)),
              householdDebtsStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(const [])),
              currentHouseholdMembersStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(members)),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ReportsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Data terakhir disinkron'), findsOneWidget);
      },
    );

    testWidgets(
      'Menampilkan grafik 6 bulan terakhir & mengekspor laporan CSV dan PDF',
      (tester) async {
        final now = DateTime.now();
        final expenses = [
          ExpenseEntity(
            id: 'tx_now_1',
            householdId: 'kos_1',
            title: 'Beli Beras & Telur',
            amountTotal: 100000,
            category: ExpenseCategory.makanan,
            payerUid: 'u_bima',
            splitMode: SplitMode.equal,
            participants: const [
              ExpenseParticipant(
                uid: 'u_bima',
                displayName: 'Bima',
                share: 50000,
              ),
              ExpenseParticipant(
                uid: 'u_dinda',
                displayName: 'Dinda',
                share: 50000,
              ),
            ],
            participantUids: const ['u_bima', 'u_dinda'],
            createdBy: 'u_bima',
            createdAt: now,
          ),
        ];
        final household = HouseholdEntity(
          id: 'kos_1',
          name: 'Kontrakan Melati',
          inviteCode: 'MLT123',
          createdBy: 'u_bima',
          createdAt: DateTime(2026, 11, 1),
        );
        final sharer = _FakeReportExportSharer();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authNotifierProvider.overrideWith(_FakeAuthNotifier.new),
              currentHouseholdStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(household)),
              householdExpensesStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(expenses)),
              householdDebtsStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(const [])),
              currentHouseholdMembersStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(members)),
              reportExportSharerProvider.overrideWithValue(sharer),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ReportsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tren 6 Bulan Terakhir'), findsOneWidget);

        await tester.ensureVisible(find.text('Ekspor CSV'));
        await tester.tap(find.text('Ekspor CSV'));
        await tester.pumpAndSettle();

        expect(sharer.lastMimeType, 'text/csv');
        expect(sharer.lastFileName, endsWith('.csv'));
        expect(find.text('Laporan CSV siap dibagikan.'), findsOneWidget);

        await tester.ensureVisible(find.text('Ekspor PDF'));
        await tester.tap(find.text('Ekspor PDF'));
        await tester.pumpAndSettle();

        expect(sharer.lastMimeType, 'application/pdf');
        expect(sharer.lastFileName, endsWith('.pdf'));
        expect(find.text('Laporan PDF siap dibagikan.'), findsOneWidget);
      },
    );
  });
}
