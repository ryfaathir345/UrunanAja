import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urunanaja/app/app.dart';
import 'package:urunanaja/features/auth/domain/entities/user_entity.dart';
import 'package:urunanaja/features/auth/presentation/providers/auth_provider.dart';

class FakeSmokeTestAuthNotifier extends AuthNotifier {
  @override
  FutureOr<UserEntity?> build() {
    return null; // Pengguna awal belum login (menampilkan LoginScreen)
  }
}

void main() {
  testWidgets('UrunanAjaApp initialization smoke test', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(FakeSmokeTestAuthNotifier.new),
        ],
        child: const UrunanAjaApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(UrunanAjaApp), findsOneWidget);
  });
}
