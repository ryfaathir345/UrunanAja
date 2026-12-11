import 'dart:async';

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
import 'package:urunanaja/features/expenses/presentation/screens/home_screen.dart';
import 'package:urunanaja/features/household/domain/entities/household_entity.dart';
import 'package:urunanaja/features/household/presentation/providers/household_provider.dart';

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
  final household = HouseholdEntity(
    id: 'kos_1',
    name: 'Kontrakan Melati',
    inviteCode: 'MLT123',
    createdBy: 'u_bima',
    createdAt: DateTime(2026, 11, 1),
  );

  group('HomeScreen Offline & Sync Status Tests (Blok B2)', () {
    testWidgets(
      'Menampilkan "Data terakhir disinkron" saat offline dan "Menunggu sinkron" saat ada pending write',
      (tester) async {
        final pendingExpense = ExpenseEntity(
          id: 'tx_offline',
          householdId: 'kos_1',
          title: 'Beli Galon Offline',
          amountTotal: 20000,
          category: ExpenseCategory.lainnya,
          payerUid: 'u_bima',
          splitMode: SplitMode.equal,
          participants: const [
            ExpenseParticipant(
              uid: 'u_bima',
              displayName: 'Bima',
              share: 10000,
            ),
            ExpenseParticipant(
              uid: 'u_dinda',
              displayName: 'Dinda',
              share: 10000,
            ),
          ],
          participantUids: const ['u_bima', 'u_dinda'],
          createdBy: 'u_bima',
          createdAt: DateTime(2026, 12, 11, 9, 0),
          isFromCache: true,
          hasPendingWrites: true,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authNotifierProvider.overrideWith(_FakeAuthNotifier.new),
              isOnlineProvider.overrideWith((ref) => Stream.value(false)),
              currentHouseholdStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(household)),
              householdExpensesStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value([pendingExpense])),
              householdDebtsStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(const <DebtEntity>[])),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const HomeScreen(),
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
