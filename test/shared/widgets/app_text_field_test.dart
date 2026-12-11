import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/theme/app_theme.dart';
import 'package:urunanaja/shared/widgets/app_text_field.dart';

void main() {
  Widget wrapWidget(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    );
  }

  group('AppTextField Tests', () {
    testWidgets('renders label and hint text', (WidgetTester tester) async {
      await tester.pumpWidget(
        wrapWidget(
          const AppTextField(
            label: 'Nama Pengeluaran',
            hint: 'Contoh: Token Listrik',
          ),
        ),
      );

      expect(find.text('Nama Pengeluaran'), findsOneWidget);
      expect(find.text('Contoh: Token Listrik'), findsOneWidget);
    });

    testWidgets('enters text and triggers onChanged', (
      WidgetTester tester,
    ) async {
      String changedValue = '';

      await tester.pumpWidget(
        wrapWidget(
          AppTextField(
            label: 'Nominal',
            onChanged: (val) => changedValue = val,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), '50000');
      expect(changedValue, '50000');
    });

    testWidgets('displays errorText when provided', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWidget(
          const AppTextField(
            label: 'Nominal',
            errorText: 'Nominal harus lebih dari Rp 0',
          ),
        ),
      );

      expect(find.text('Nominal harus lebih dari Rp 0'), findsOneWidget);
    });
  });
}
