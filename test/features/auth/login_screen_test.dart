import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/theme/app_theme.dart';
import 'package:urunanaja/features/auth/domain/entities/user_entity.dart';
import 'package:urunanaja/features/auth/presentation/providers/auth_provider.dart';
import 'package:urunanaja/features/auth/presentation/screens/login_screen.dart';
import 'package:urunanaja/shared/widgets/app_primary_button.dart';

class MockAuthNotifier extends AuthNotifier {
  final UserEntity? initialUser;
  bool wasLoginCalled = false;
  bool wasRegisterCalled = false;
  bool wasSignOutCalled = false;
  String? lastEmail;
  String? lastPassword;
  String? lastName;
  bool shouldFail = false;

  MockAuthNotifier({this.initialUser});

  @override
  FutureOr<UserEntity?> build() {
    return initialUser;
  }

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    lastEmail = email;
    lastPassword = password;
    wasLoginCalled = true;
    if (shouldFail) {
      throw Exception('Email atau kata sandi salah');
    }
    state = AsyncData(
      UserEntity(id: 'mock_uid', email: email, displayName: 'User'),
    );
  }

  @override
  Future<void> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    lastName = name;
    lastEmail = email;
    lastPassword = password;
    wasRegisterCalled = true;
    if (shouldFail) {
      throw Exception('Email sudah digunakan');
    }
    state = AsyncData(
      UserEntity(id: 'mock_new_uid', email: email, displayName: name),
    );
  }

  @override
  Future<void> signOut() async {
    wasSignOutCalled = true;
    state = const AsyncData(null);
  }
}

void main() {
  Widget createLoginWidget({
    required MockAuthNotifier mockNotifier,
    bool isRegister = false,
  }) {
    return ProviderScope(
      overrides: [authNotifierProvider.overrideWith(() => mockNotifier)],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: LoginScreen(initialIsRegister: isRegister),
      ),
    );
  }

  group('LoginScreen Widget & Validation Tests', () {
    testWidgets('Tampil form Masuk dengan elemen lengkap (SCR-02)', (
      tester,
    ) async {
      final mockNotifier = MockAuthNotifier();
      await tester.pumpWidget(createLoginWidget(mockNotifier: mockNotifier));
      await tester.pumpAndSettle();

      expect(find.text('URUNANAJA'), findsOneWidget);
      expect(find.text('Masuk ke Rumah Kost'), findsOneWidget);
      expect(find.text('Masuk'), findsOneWidget); // Tab 'Masuk'
      expect(find.text('Daftar Akun'), findsOneWidget); // Tab 'Daftar Akun'
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Kata Sandi'), findsOneWidget);
      expect(find.text('Masuk Sekarang'), findsOneWidget);
      expect(find.text('Masuk dengan Google'), findsOneWidget);
      expect(
        find.text('Daftar'),
        findsOneWidget,
      ); // Switch prompt button teks 'Daftar'
    });

    testWidgets(
      'Validasi form Login: Email & Password kosong -> Error muncul',
      (tester) async {
        final mockNotifier = MockAuthNotifier();
        await tester.pumpWidget(createLoginWidget(mockNotifier: mockNotifier));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(AppPrimaryButton));
        await tester.pumpAndSettle();

        expect(find.text('Email wajib diisi'), findsOneWidget);
        expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
        expect(mockNotifier.wasLoginCalled, isFalse);
      },
    );

    testWidgets(
      'Validasi form Login: Format email tidak valid -> Error muncul',
      (tester) async {
        final mockNotifier = MockAuthNotifier();
        await tester.pumpWidget(createLoginWidget(mockNotifier: mockNotifier));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, 'nama@email.com'),
          'invalidemail',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Minimal 8 karakter'),
          'password123',
        );
        await tester.tap(find.byType(AppPrimaryButton));
        await tester.pumpAndSettle();

        expect(find.text('Format email tidak valid'), findsOneWidget);
        expect(mockNotifier.wasLoginCalled, isFalse);
      },
    );

    testWidgets(
      'Validasi form Login: Password kurang dari 8 karakter -> Error muncul',
      (tester) async {
        final mockNotifier = MockAuthNotifier();
        await tester.pumpWidget(createLoginWidget(mockNotifier: mockNotifier));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, 'nama@email.com'),
          'bima@test.com',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Minimal 8 karakter'),
          'short',
        );
        await tester.tap(find.byType(AppPrimaryButton));
        await tester.pumpAndSettle();

        expect(find.text('Kata sandi minimal 8 karakter'), findsOneWidget);
        expect(mockNotifier.wasLoginCalled, isFalse);
      },
    );

    testWidgets('Form Login valid -> Memanggil signInWithEmailAndPassword', (
      tester,
    ) async {
      final mockNotifier = MockAuthNotifier();
      await tester.pumpWidget(createLoginWidget(mockNotifier: mockNotifier));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'nama@email.com'),
        'bima@test.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Minimal 8 karakter'),
        'password123',
      );
      await tester.tap(find.byType(AppPrimaryButton));
      await tester.pumpAndSettle();

      expect(mockNotifier.wasLoginCalled, isTrue);
      expect(mockNotifier.lastEmail, 'bima@test.com');
      expect(mockNotifier.lastPassword, 'password123');
    });

    testWidgets(
      'Beralih ke tab Daftar Akun -> Form pendaftaran tampil lengkap',
      (tester) async {
        final mockNotifier = MockAuthNotifier();
        await tester.pumpWidget(createLoginWidget(mockNotifier: mockNotifier));
        await tester.pumpAndSettle();

        // Tap tab 'Daftar Akun'
        await tester.tap(find.text('Daftar Akun'));
        await tester.pumpAndSettle();

        expect(find.text('Daftar Akun Baru'), findsOneWidget);
        expect(find.text('Nama Lengkap'), findsOneWidget);
        expect(find.text('Ulangi Kata Sandi'), findsOneWidget);
        expect(find.text('Daftar Sekarang'), findsOneWidget);
      },
    );

    testWidgets(
      'Validasi Registrasi: Konfirmasi password beda -> Error muncul',
      (tester) async {
        final mockNotifier = MockAuthNotifier();
        await tester.pumpWidget(
          createLoginWidget(mockNotifier: mockNotifier, isRegister: true),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, 'Contoh: Bima Prasetyo'),
          'Bima Prasetyo',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'nama@email.com'),
          'bima@test.com',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Minimal 8 karakter'),
          'password123',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Masukkan kembali kata sandi'),
          'differentpass',
        );
        await tester.tap(find.byType(AppPrimaryButton));
        await tester.pumpAndSettle();

        expect(find.text('Konfirmasi kata sandi tidak cocok'), findsOneWidget);
        expect(mockNotifier.wasRegisterCalled, isFalse);
      },
    );

    testWidgets(
      'Form Registrasi valid -> Memanggil registerWithEmailAndPassword',
      (tester) async {
        final mockNotifier = MockAuthNotifier();
        await tester.pumpWidget(
          createLoginWidget(mockNotifier: mockNotifier, isRegister: true),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, 'Contoh: Bima Prasetyo'),
          'Bima Prasetyo',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'nama@email.com'),
          'bima@test.com',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Minimal 8 karakter'),
          'password123',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Masukkan kembali kata sandi'),
          'password123',
        );
        await tester.tap(find.byType(AppPrimaryButton));
        await tester.pumpAndSettle();

        expect(mockNotifier.wasRegisterCalled, isTrue);
        expect(mockNotifier.lastName, 'Bima Prasetyo');
        expect(mockNotifier.lastEmail, 'bima@test.com');
        expect(mockNotifier.lastPassword, 'password123');
      },
    );
  });
}
