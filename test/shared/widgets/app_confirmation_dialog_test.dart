import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/theme/app_theme.dart';
import 'package:urunanaja/shared/widgets/app_confirmation_dialog.dart';

void main() {
  Widget wrapWidget(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: child),
    );
  }

  group('AppConfirmationDialog Tests', () {
    testWidgets('displays title, message, and handles confirm tap', (
      WidgetTester tester,
    ) async {
      bool confirmed = false;

      await tester.pumpWidget(
        wrapWidget(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                AppConfirmationDialog.show(
                  context: context,
                  title: 'Konfirmasi Pelunasan',
                  message:
                      'Apakah kamu yakin ingin mengonfirmasi pelunasan ini?',
                  confirmLabel: 'Ya, Konfirmasi',
                  cancelLabel: 'Batal',
                ).then((val) {
                  if (val == true) confirmed = true;
                });
              },
              child: const Text('Buka Dialog'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('Konfirmasi Pelunasan'), findsOneWidget);
      expect(
        find.text('Apakah kamu yakin ingin mengonfirmasi pelunasan ini?'),
        findsOneWidget,
      );
      expect(find.text('Batal'), findsOneWidget);
      expect(find.text('Ya, Konfirmasi'), findsOneWidget);

      await tester.tap(find.text('Ya, Konfirmasi'));
      await tester.pumpAndSettle();

      expect(confirmed, isTrue);
    });

    testWidgets('handles cancel tap and closes dialog', (
      WidgetTester tester,
    ) async {
      bool? result = true;

      await tester.pumpWidget(
        wrapWidget(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                AppConfirmationDialog.show(
                  context: context,
                  title: 'Hapus Data',
                  message: 'Yakin?',
                  isDestructive: true,
                ).then((val) {
                  result = val;
                });
              },
              child: const Text('Buka Dialog'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Dialog'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(result, isFalse);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });
}
