import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/core/theme/app_theme.dart';
import 'package:urunanaja/features/auth/domain/entities/user_entity.dart';
import 'package:urunanaja/features/auth/presentation/providers/auth_provider.dart';
import 'package:urunanaja/features/household/domain/entities/household_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_member_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_role.dart';
import 'package:urunanaja/features/household/domain/repositories/household_repository.dart';
import 'package:urunanaja/features/household/presentation/providers/household_provider.dart';
import 'package:urunanaja/features/profile/presentation/screens/profile_screen.dart';

class _FakeHouseholdRepository implements HouseholdRepository {
  String? updatedPhone;
  bool shouldFail = false;

  @override
  Future<void> updateMemberPhone({
    required String householdId,
    required String uid,
    required String phone,
  }) async {
    if (shouldFail) {
      throw const ServerFailure('Gagal menyimpan nomor telepon.');
    }
    updatedPhone = phone;
  }

  @override
  Future<HouseholdEntity> createHousehold({
    required String name,
    required String userDisplayName,
  }) => throw UnimplementedError();

  @override
  Future<HouseholdEntity?> getHousehold(String householdId) =>
      throw UnimplementedError();

  @override
  Future<List<HouseholdMemberEntity>> getMembers(String householdId) async =>
      const [];

  @override
  Future<String?> getUserHouseholdId(String uid) async => 'kos_1';

  @override
  Future<HouseholdEntity> joinHousehold({
    required String inviteCode,
    required String userDisplayName,
  }) => throw UnimplementedError();

  @override
  Stream<HouseholdEntity?> watchHousehold(String householdId) =>
      const Stream.empty();

  @override
  Stream<List<HouseholdMemberEntity>> watchMembers(String householdId) =>
      const Stream.empty();

  @override
  Stream<String?> watchUserHouseholdId(String uid) => Stream.value('kos_1');
}

class _FakeAuthNotifier extends AuthNotifier {
  @override
  FutureOr<UserEntity?> build() {
    return const UserEntity(
      id: 'u_bima',
      email: 'bima@urunanaja.app',
      displayName: 'Bima Prasetyo',
      emailVerified: true,
      householdStatus: HouseholdStatus.hasHousehold,
      householdId: 'kos_1',
    );
  }
}

void main() {
  final household = HouseholdEntity(
    id: 'kos_1',
    name: 'Kontrakan Melati 12',
    inviteCode: 'MLT8KQ',
    createdBy: 'u_bima',
    createdAt: DateTime(2026, 11, 1),
  );
  final members = [
    HouseholdMemberEntity(
      uid: 'u_bima',
      displayName: 'Bima Prasetyo',
      role: HouseholdRole.coordinator,
      joinOrder: 1,
      joinedAt: DateTime(2026, 11, 1),
    ),
  ];

  group('ProfileScreen Accessibility & Font Scale 200% Tests (Blok A3)', () {
    testWidgets(
      'Tombol Salin memenuhi touch target >= 48dp dan layar bebas overflow pada skala font 200%',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authNotifierProvider.overrideWith(_FakeAuthNotifier.new),
              currentHouseholdStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(household)),
              currentHouseholdMembersStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(members)),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              builder: (context, widget) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(2.0)),
                child: widget!,
              ),
              home: const ProfileScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final salinBtn = find.widgetWithText(OutlinedButton, 'Salin');
        expect(salinBtn, findsOneWidget);
        expect(tester.getSize(salinBtn).height, greaterThanOrEqualTo(48.0));
      },
    );
  });

  group('ProfileScreen Phone Edit Tests (Blok B1)', () {
    testWidgets(
      'Pengguna dapat memperbarui nomor 08... dan ditolak jika format tidak valid',
      (tester) async {
        final fakeRepo = _FakeHouseholdRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authNotifierProvider.overrideWith(_FakeAuthNotifier.new),
              householdRepositoryProvider.overrideWithValue(fakeRepo),
              currentHouseholdStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(household)),
              currentHouseholdMembersStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(members)),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ProfileScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final phoneTile = find.text('Nomor WhatsApp / Telepon');
        await tester.ensureVisible(phoneTile);
        await tester.tap(phoneTile);
        await tester.pumpAndSettle();

        final phoneField = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        );
        await tester.enterText(phoneField, '0215551234');
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Format nomor telepon tidak valid'),
          findsOneWidget,
        );
        expect(fakeRepo.updatedPhone, isNull);

        await tester.enterText(phoneField, '081234567890');
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(fakeRepo.updatedPhone, '+6281234567890');
        expect(
          find.text('Nomor telepon +6281234567890 berhasil disimpan.'),
          findsOneWidget,
        );
      },
    );
  });
}
