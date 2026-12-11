import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/theme/app_theme.dart';
import 'package:urunanaja/features/auth/domain/entities/user_entity.dart';
import 'package:urunanaja/features/auth/presentation/providers/auth_provider.dart';
import 'package:urunanaja/features/chores/domain/entities/chore_entity.dart';
import 'package:urunanaja/features/chores/domain/repositories/chore_repository.dart';
import 'package:urunanaja/features/chores/presentation/providers/chore_provider.dart';
import 'package:urunanaja/features/chores/presentation/screens/chores_screen.dart';
import 'package:urunanaja/features/expenses/domain/entities/debt_entity.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_category.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_entity.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_participant.dart';
import 'package:urunanaja/features/expenses/domain/entities/split_mode.dart';
import 'package:urunanaja/features/expenses/presentation/providers/expense_provider.dart';
import 'package:urunanaja/features/expenses/presentation/screens/expense_detail_screen.dart';
import 'package:urunanaja/features/expenses/presentation/screens/home_screen.dart';
import 'package:urunanaja/features/expenses/presentation/screens/new_expense_screen.dart';
import 'package:urunanaja/features/reports/presentation/screens/reports_screen.dart';

class _FakeAuthNotifier extends AuthNotifier {
  @override
  FutureOr<UserEntity?> build() {
    return const UserEntity(
      id: 'u_bima',
      email: 'bima@test.com',
      displayName: 'Bima Prasetyo',
      householdStatus: HouseholdStatus.hasHousehold,
      householdId: 'kos_1',
    );
  }
}

class _FakeChoreRepository implements ChoreRepository {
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
      task: 'Sapu & Pel Dapur Bersama',
      assigneeUid: 'u_bima',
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
  Widget wrapWithScale200(Widget child) {
    return ProviderScope(
      overrides: [
        authNotifierProvider.overrideWith(_FakeAuthNotifier.new),
        choreRepositoryProvider.overrideWithValue(_FakeChoreRepository()),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, widget) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2.0)),
          child: widget!,
        ),
        home: child,
      ),
    );
  }

  group('Accessibility & Font Scaling 200% Audit (DEC-009)', () {
    testWidgets('HomeScreen bebas overflow pada skala font 200%', (
      tester,
    ) async {
      await tester.pumpWidget(wrapWithScale200(const HomeScreen()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('TOTAL UTANG SAYA'), findsOneWidget);
    });

    testWidgets(
      'ChoresScreen tombol Tandai Selesai memenuhi touch target >= 48dp',
      (tester) async {
        await tester.pumpWidget(wrapWithScale200(const ChoresScreen()));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final buttonSize = tester.getSize(
          find.widgetWithText(FilledButton, 'Tandai Selesai'),
        );
        expect(buttonSize.height, greaterThanOrEqualTo(48.0));
      },
    );

    testWidgets('ReportsScreen bebas overflow pada skala font 200%', (
      tester,
    ) async {
      await tester.pumpWidget(wrapWithScale200(const ReportsScreen()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('TOTAL PENGELUARAN BULAN INI'), findsOneWidget);
    });

    testWidgets('NewExpenseScreen bebas overflow pada skala font 200%', (
      tester,
    ) async {
      await tester.pumpWidget(wrapWithScale200(const NewExpenseScreen()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Simpan Transaksi'), findsOneWidget);
    });

    testWidgets('ExpenseDetailScreen bebas overflow pada skala font 200%', (
      tester,
    ) async {
      const args = (householdId: 'kos_1', transactionId: 'tx_1');
      final sampleExpense = ExpenseEntity(
        id: 'tx_1',
        householdId: 'kos_1',
        title: 'Belanja Pasar Minggu',
        amountTotal: 186500,
        category: ExpenseCategory.makanan,
        payerUid: 'u_bima',
        splitMode: SplitMode.equal,
        participants: const [
          ExpenseParticipant(uid: 'u_bima', displayName: 'Bima', share: 93250),
          ExpenseParticipant(
            uid: 'u_dinda',
            displayName: 'Dinda',
            share: 93250,
          ),
        ],
        participantUids: const ['u_bima', 'u_dinda'],
        createdBy: 'u_bima',
        createdAt: DateTime(2026, 12, 10),
      );
      final sampleDebt = DebtEntity(
        id: 'tx_1_u_dinda',
        transactionId: 'tx_1',
        householdId: 'kos_1',
        fromUid: 'u_dinda',
        toUid: 'u_bima',
        amount: 93250,
        status: DebtStatus.menungguKonfirmasi,
        createdAt: DateTime(2026, 12, 10),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authNotifierProvider.overrideWith(_FakeAuthNotifier.new),
            expenseDetailStreamProvider(args)
                .overrideWith((ref) => Stream.value(sampleExpense)),
            transactionDebtsStreamProvider(args)
                .overrideWith((ref) => Stream.value([sampleDebt])),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, widget) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2.0)),
              child: widget!,
            ),
            home: const ExpenseDetailScreen(transactionId: 'tx_1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Belanja Pasar Minggu'), findsOneWidget);
      final confirmButtonSize = tester.getSize(
        find.widgetWithText(FilledButton, 'Konfirmasi Diterima'),
      );
      expect(confirmButtonSize.height, greaterThanOrEqualTo(48.0));
    });
  });
}
