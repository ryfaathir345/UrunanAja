import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/theme/app_theme.dart';
import 'package:urunanaja/shared/widgets/app_primary_button.dart';
import 'package:urunanaja/shared/widgets/app_secondary_button.dart';

void main() {
  Widget wrapWidget(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('AppPrimaryButton Tests', () {
    testWidgets('renders label and triggers onPressed on tap', (
      WidgetTester tester,
    ) async {
      bool tapped = false;

      await tester.pumpWidget(
        wrapWidget(
          AppPrimaryButton(label: 'Simpan', onPressed: () => tapped = true),
        ),
      );

      expect(find.text('Simpan'), findsOneWidget);
      await tester.tap(find.byType(AppPrimaryButton));
      await tester.pump();
      expect(tapped, isTrue);
    });

    testWidgets('shows loading indicator and does not trigger onPressed', (
      WidgetTester tester,
    ) async {
      bool tapped = false;

      await tester.pumpWidget(
        wrapWidget(
          AppPrimaryButton(
            label: 'Simpan',
            isLoading: true,
            onPressed: () => tapped = true,
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Simpan'), findsNothing);

      await tester.tap(find.byType(AppPrimaryButton));
      await tester.pump();
      expect(tapped, isFalse);
    });

    testWidgets('disabled button does not trigger onPressed', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWidget(const AppPrimaryButton(label: 'Disabled', onPressed: null)),
      );

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });
  });

  group('AppSecondaryButton Tests', () {
    testWidgets('renders label and handles tap', (WidgetTester tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        wrapWidget(
          AppSecondaryButton(label: 'Kembali', onPressed: () => tapped = true),
        ),
      );

      expect(find.text('Kembali'), findsOneWidget);
      await tester.tap(find.byType(AppSecondaryButton));
      await tester.pump();
      expect(tapped, isTrue);
    });
  });
}
