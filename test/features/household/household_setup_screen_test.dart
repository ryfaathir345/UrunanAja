import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/theme/app_theme.dart';
import 'package:urunanaja/features/auth/domain/entities/user_entity.dart';
import 'package:urunanaja/features/auth/presentation/providers/auth_provider.dart';
import 'package:urunanaja/features/household/domain/entities/household_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_member_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_role.dart';
import 'package:urunanaja/features/household/presentation/providers/household_provider.dart';
import 'package:urunanaja/features/household/presentation/screens/household_setup_screen.dart';
import 'package:urunanaja/shared/widgets/app_primary_button.dart';
import 'package:urunanaja/shared/widgets/app_text_field.dart';

class MockHouseholdNotifier extends HouseholdNotifier {
  bool wasCreateCalled = false;
  bool wasJoinCalled = false;
  String? lastName;
  String? lastCode;
  String? lastDisplayName;
  bool shouldFail = false;
  String failureMessage = 'Error occurred';

  @override
  FutureOr<HouseholdEntity?> build() => null;

  @override
  Future<HouseholdEntity> createHousehold({
    required String name,
    required String userDisplayName,
  }) async {
    wasCreateCalled = true;
    lastName = name;
    lastDisplayName = userDisplayName;
    if (shouldFail) {
      throw Exception(failureMessage);
    }
    return HouseholdEntity(
      id: 'house_test',
      name: name,
      inviteCode: 'TEST12',
      createdBy: 'user_123',
      createdAt: DateTime.now(),
      members: [
        HouseholdMemberEntity(
          uid: 'user_123',
          displayName: userDisplayName,
          role: HouseholdRole.coordinator,
          joinOrder: 1,
          joinedAt: DateTime.now(),
        ),
      ],
    );
  }

  @override
  Future<HouseholdEntity> joinHousehold({
    required String inviteCode,
    required String userDisplayName,
  }) async {
    wasJoinCalled = true;
    lastCode = inviteCode;
    lastDisplayName = userDisplayName;
    if (shouldFail) {
      throw Exception(failureMessage);
    }
    return HouseholdEntity(
      id: 'house_test',
      name: 'Rumah Bergabung',
      inviteCode: inviteCode,
      createdBy: 'other_user',
      createdAt: DateTime.now(),
      members: [
        HouseholdMemberEntity(
          uid: 'user_123',
          displayName: userDisplayName,
          role: HouseholdRole.member,
          joinOrder: 2,
          joinedAt: DateTime.now(),
        ),
      ],
    );
  }
}

class FakeUserAuthNotifier extends AuthNotifier {
  @override
  FutureOr<UserEntity?> build() {
    return const UserEntity(
      id: 'user_123',
      email: 'user@test.com',
      displayName: 'Bima Test',
      householdStatus: HouseholdStatus.noHousehold,
    );
  }
}

void main() {
  Widget createSetupWidget({
    required MockHouseholdNotifier mockHouseholdNotifier,
    HouseholdSetupMode initialMode = HouseholdSetupMode.create,
  }) {
    return ProviderScope(
      overrides: [
        authNotifierProvider.overrideWith(FakeUserAuthNotifier.new),
        householdNotifierProvider.overrideWith(() => mockHouseholdNotifier),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: HouseholdSetupScreen(initialMode: initialMode),
      ),
    );
  }

  group('HouseholdSetupScreen Widget Tests (SCR-03)', () {
    testWidgets('1. Tampil dua opsi Buat Rumah dan Gabung Rumah', (
      tester,
    ) async {
      final mockNotifier = MockHouseholdNotifier();
      await tester.pumpWidget(
        createSetupWidget(mockHouseholdNotifier: mockNotifier),
      );
      await tester.pumpAndSettle();

      expect(find.text('Satu langkah lagi'), findsOneWidget);
      expect(find.text('Buat rumah baru'), findsOneWidget);
      expect(find.text('Gabung rumah'), findsOneWidget);
      expect(find.text('Sebagai koordinator pencatat'), findsOneWidget);
      expect(find.text('Gunakan 6 digit kode undangan'), findsOneWidget);
      expect(find.text('Buat rumah'), findsOneWidget); // tombol create
    });

    testWidgets('2. Validasi form Buat Rumah: nama kurang dari 3 karakter', (
      tester,
    ) async {
      final mockNotifier = MockHouseholdNotifier();
      await tester.pumpWidget(
        createSetupWidget(mockHouseholdNotifier: mockNotifier),
      );
      await tester.pumpAndSettle();

      // Masukkan nama kurang dari 3 karakter
      final nameField = find.widgetWithText(AppTextField, 'Nama kontrakan');
      await tester.enterText(nameField, 'AB');
      await tester.tap(find.byType(AppPrimaryButton));
      await tester.pumpAndSettle();

      expect(
        find.text('Nama rumah harus memiliki 3 hingga 40 karakter'),
        findsOneWidget,
      );
      expect(mockNotifier.wasCreateCalled, isFalse);
    });

    testWidgets('3. Buat Rumah valid -> Memanggil createHousehold', (
      tester,
    ) async {
      final mockNotifier = MockHouseholdNotifier();
      await tester.pumpWidget(
        createSetupWidget(mockHouseholdNotifier: mockNotifier),
      );
      await tester.pumpAndSettle();

      final nameField = find.widgetWithText(AppTextField, 'Nama kontrakan');
      await tester.enterText(nameField, 'Kontrakan Gajayana 14');
      await tester.tap(find.byType(AppPrimaryButton));
      await tester.pumpAndSettle();

      expect(mockNotifier.wasCreateCalled, isTrue);
      expect(mockNotifier.lastName, 'Kontrakan Gajayana 14');
    });

    testWidgets(
      '4. Pindah ke mode Gabung Rumah -> Form input 6 karakter tampil',
      (tester) async {
        final mockNotifier = MockHouseholdNotifier();
        await tester.pumpWidget(
          createSetupWidget(mockHouseholdNotifier: mockNotifier),
        );
        await tester.pumpAndSettle();

        // Tap opsi Gabung Rumah
        await tester.tap(find.text('Gabung rumah'));
        await tester.pumpAndSettle();

        expect(find.text('Kode undangan 6 karakter'), findsOneWidget);
        expect(
          find.text('Minta kode dari koordinator rumahmu'),
          findsOneWidget,
        );
        expect(find.text('Gabung'), findsOneWidget); // tombol join
      },
    );

    testWidgets('5. Gabung Rumah: Validasi kode kurang dari 6 karakter', (
      tester,
    ) async {
      final mockNotifier = MockHouseholdNotifier();
      await tester.pumpWidget(
        createSetupWidget(
          mockHouseholdNotifier: mockNotifier,
          initialMode: HouseholdSetupMode.join,
        ),
      );
      await tester.pumpAndSettle();

      // Scroll ke tombol dan tap
      await tester.ensureVisible(find.byType(AppPrimaryButton));
      await tester.tap(find.byType(AppPrimaryButton));
      await tester.pumpAndSettle();

      expect(find.text('Kode undangan harus tepat 6 karakter'), findsOneWidget);
      expect(mockNotifier.wasJoinCalled, isFalse);
    });

    testWidgets(
      '6. Gabung Rumah gagal (kode tidak ditemukan) -> Banner error tampil',
      (tester) async {
        final mockNotifier = MockHouseholdNotifier();
        mockNotifier.shouldFail = true;
        mockNotifier.failureMessage =
            'Kode undangan tidak ditemukan. Mohon periksa kembali.';

        await tester.pumpWidget(
          createSetupWidget(
            mockHouseholdNotifier: mockNotifier,
            initialMode: HouseholdSetupMode.join,
          ),
        );
        await tester.pumpAndSettle();

        // Isi kode 6 karakter via TextField
        final hiddenInput = find.byType(TextField).first;
        await tester.enterText(hiddenInput, 'WRONG1');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byType(AppPrimaryButton));
        await tester.tap(find.byType(AppPrimaryButton));
        await tester.pumpAndSettle();

        expect(mockNotifier.wasJoinCalled, isTrue);
        expect(mockNotifier.lastCode, 'WRONG1');
        expect(
          find.text('Kode undangan tidak ditemukan. Mohon periksa kembali.'),
          findsOneWidget,
        );
      },
    );
  });
}
