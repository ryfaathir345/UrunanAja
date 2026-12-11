import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/theme/app_theme.dart';
import 'package:urunanaja/shared/widgets/app_status_chip.dart';

void main() {
  Widget wrapWidget(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('AppStatusChip Tests', () {
    testWidgets('renders Lunas chip with check icon and text', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWidget(const AppStatusChip(status: AppStatusType.lunas)),
      );

      expect(find.text('Lunas'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    });

    testWidgets('renders Belum Bayar chip with alert icon and text', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWidget(const AppStatusChip(status: AppStatusType.belumBayar)),
      );

      expect(find.text('Belum Bayar'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('renders Menunggu chip with clock icon and text', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWidget(const AppStatusChip(status: AppStatusType.menunggu)),
      );

      expect(find.text('Menunggu'), findsOneWidget);
      expect(find.byIcon(Icons.schedule), findsOneWidget);
    });

    testWidgets('renders custom label correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        wrapWidget(
          const AppStatusChip(
            status: AppStatusType.menunggu,
            customLabel: 'Menunggu Konfirmasi',
          ),
        ),
      );

      expect(find.text('Menunggu Konfirmasi'), findsOneWidget);
    });
  });
}
