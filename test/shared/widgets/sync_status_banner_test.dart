import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/theme/app_theme.dart';
import 'package:urunanaja/shared/widgets/sync_status_banner.dart';

void main() {
  group('SyncStatusBanner (P1-2)', () {
    testWidgets('tersembunyi saat online dan sudah tersinkron', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: SyncStatusBanner(
              isOffline: false,
              isFromCache: false,
              hasPendingWrites: false,
            ),
          ),
        ),
      );

      expect(find.text('Menunggu sinkron'), findsNothing);
      expect(find.text('Data terakhir disinkron'), findsNothing);
    });

    testWidgets(
      'menampilkan "Data terakhir disinkron" saat offline atau membaca cache',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: SyncStatusBanner(
                isOffline: true,
                isFromCache: true,
                hasPendingWrites: false,
              ),
            ),
          ),
        );

        expect(find.text('Data terakhir disinkron'), findsOneWidget);
        expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
      },
    );

    testWidgets(
      'memprioritaskan "Menunggu sinkron" saat ada tulis lokal tertunda & bebas overflow pada 200% font scale',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, widget) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2.0)),
              child: widget!,
            ),
            home: const Scaffold(
              body: Padding(
                padding: EdgeInsets.all(20),
                child: SyncStatusBanner(
                  isOffline: true,
                  isFromCache: true,
                  hasPendingWrites: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Menunggu sinkron'), findsOneWidget);
        expect(find.byIcon(Icons.cloud_upload_outlined), findsOneWidget);
      },
    );
  });
}
