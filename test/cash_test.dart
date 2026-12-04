import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_pos/utils/money.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/utils/cash.dart';
import 'package:wizard_pos/widgets/cash_payment_dialog.dart';

void main() {
  group('change and quick amounts', () {
    test('change is tendered minus total, rounded to cents', () {
      expect(changeFor(20, 13.7), 6.3);
      expect(changeFor(0.3, 0.1), 0.2);
      expect(changeFor(10, 10), 0);
    });

    test('less than the total has no change', () {
      expect(changeFor(9.99, 10), isNull);
    });

    test('quick amounts: exact first, then the next notes, no repeats', () {
      expect(cashQuickAmounts(13.7), [13.7, 15, 20, 50, 100]);
      expect(cashQuickAmounts(10), [10, 50, 100, 500, 1000]);
    });
  });

  group('cash dialog', () {
    Future<void> open(
        WidgetTester tester, void Function(double?) onResult) async {
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        locale: const Locale('en'),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => onResult(await showCashPaymentDialog(context,
                total: 13.7, currency: 'SAR')),
            child: const Text('open'),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('starts at the exact total with zero change', (tester) async {
      double? result = -1;
      await open(tester, (v) => result = v);
      expect(find.text('Cash payment'), findsOneWidget);
      expect(find.text(formatMoney(0.0, 'SAR')), findsOneWidget);
      await tester.tap(find.text('Take payment'));
      await tester.pumpAndSettle();
      expect(result, 13.7);
    });

    testWidgets('a quick amount shows the change; short cash is blocked',
        (tester) async {
      double? result = -1;
      await open(tester, (v) => result = v);
      await tester.tap(find.text('20'));
      await tester.pump();
      expect(find.text(formatMoney(6.3, 'SAR')), findsOneWidget);

      await tester.enterText(find.byType(TextField), '5');
      await tester.pump();
      expect(find.text('Less than the total'), findsOneWidget);
      final button = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Take payment'));
      expect(button.onPressed, isNull);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isNull);
    });
  });
}
