import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/app/app.dart';
import 'package:urunanaja/features/auth/domain/entities/user_entity.dart';
import 'package:urunanaja/features/auth/presentation/providers/auth_provider.dart';
import 'package:urunanaja/features/auth/presentation/screens/verify_email_screen.dart';
import 'package:urunanaja/features/household/presentation/screens/household_setup_screen.dart';

class _UnverifiedAuthNotifier extends AuthNotifier {
  bool reloadCalled = false;
  bool resendCalled = false;
  bool signOutCalled = false;

  @override
  FutureOr<UserEntity?> build() {
    return const UserEntity(
      id: 'u_unverified',
      email: 'dinda@urunanaja.app',
      displayName: 'Dinda',
      emailVerified: false,
      householdStatus: HouseholdStatus.noHousehold,
    );
  }

  @override
  Future<bool> reloadUser() async {
    reloadCalled = true;
    state = AsyncData(state.asData!.value!.copyWith(emailVerified: true));
    return true;
  }

  @override
  Future<void> sendEmailVerification() async {
    resendCalled = true;
  }

  @override
  Future<void> signOut() async {
    signOutCalled = true;
    state = const AsyncData(null);
  }
}

void main() {
  group(
    'VerifyEmailScreen & Router Guard Tests (DEC-022 / OPN-002 Opsi A)',
    () {
      testWidgets(
        'Pengguna belum verifikasi email diarahkan ke VerifyEmailScreen, dan lanjut ke Setup Rumah setelah terverifikasi',
        (tester) async {
          final notifier = _UnverifiedAuthNotifier();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [authNotifierProvider.overrideWith(() => notifier)],
              child: const UrunanAjaApp(),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(VerifyEmailScreen), findsOneWidget);
          expect(find.byType(HouseholdSetupScreen), findsNothing);
          expect(find.textContaining('dinda@urunanaja.app'), findsOneWidget);

          final verifyButton = find.widgetWithText(
            FilledButton,
            'Saya Sudah Verifikasi',
          );
          final resendButton = find.widgetWithText(
            OutlinedButton,
            'Kirim Ulang Link Verifikasi',
          );
          expect(
            tester.getSize(verifyButton).height,
            greaterThanOrEqualTo(48.0),
          );
          expect(
            tester.getSize(resendButton).height,
            greaterThanOrEqualTo(48.0),
          );

          await tester.tap(resendButton);
          await tester.pumpAndSettle();
          expect(notifier.resendCalled, isTrue);

          await tester.tap(verifyButton);
          await tester.pumpAndSettle();
          expect(notifier.reloadCalled, isTrue);
          expect(find.byType(HouseholdSetupScreen), findsOneWidget);
        },
      );
    },
  );
}
