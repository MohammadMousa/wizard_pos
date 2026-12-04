import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/models/shift.dart';
import 'package:wizard_pos/models/today_order.dart';
import 'package:wizard_pos/screens/shift_screen.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/auth_service.dart';
import 'package:wizard_pos/state/permission_service.dart';
import 'package:wizard_pos/state/shift_service.dart';
import 'package:wizard_pos/utils/money.dart';

final _openedAt = DateTime.now().subtract(const Duration(hours: 2, minutes: 5));

ShiftStatus _status() => ShiftStatus.fromJson({
      'open': true,
      'mine': true,
      'shift': {
        'id': 7,
        'status': 'OPEN',
        'cashierId': 1,
        'cashierName': 'Faisal Al-Mutairi',
        'openedAt': _openedAt.toUtc().toIso8601String(),
        'openingFloat': 500,
        'cashSales': 60,
        'cashRefunds': 0,
        'paidIn': 0,
        'paidOut': 20,
        'expectedCash': 540,
        'movements': [
          {
            'type': 'PAID_OUT',
            'amount': 20,
            'reason': 'Milk delivery',
            'at': DateTime.now().toUtc().toIso8601String(),
          }
        ],
      },
    });

/// Answers the shift and order calls; nothing goes over the network.
class _Api extends ApiClient {
  _Api() : super(baseUrl: 'http://127.0.0.1:1');

  @override
  Future<ShiftStatus> shiftCurrent(String token) async => _status();

  @override
  Future<TodayOrdersPage> getTodayOrders(String token,
      {bool wholeBranch = false, int page = 0, int size = 30}) async {
    TodayOrder o(int n, double total, List<String> methods, Duration ago) =>
        TodayOrder.fromJson({
          'orderId': 'o$n',
          'displayId': n,
          'status': 'PAID',
          'total': total,
          'currency': 'SAR',
          'paymentMethods': methods,
          'createdAt': DateTime.now().subtract(ago).toUtc().toIso8601String(),
        });
    return TodayOrdersPage([
      o(12, 40, ['terminal'], const Duration(minutes: 5)),
      o(11, 60, ['cash'], const Duration(minutes: 30)),
      // Before the shift opened: not counted.
      o(10, 99, ['cash'], const Duration(hours: 5)),
    ], 3);
  }
}

Future<void> _pump(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  await LocalPrefs.init();
  authService.token = 'T';
  permissionService.update({'CASH_DRAWER'});
  addTearDown(() => permissionService.update({}));
  shiftService.setStatusForTest(_status());
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(Provider<ApiClient>.value(
    value: _Api(),
    child: const MaterialApp(
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: [Locale('en')],
      locale: Locale('en'),
      home: ShiftScreen(),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('wide: the drawer on the left, movements and sales on the right',
      (tester) async {
    await _pump(tester);
    final drawer = tester.getCenter(find.text('Expected in the drawer'));
    final moves = tester.getCenter(find.text('Cash movements'));
    expect(moves.dx, greaterThan(drawer.dx + 200));
    expect(find.text(formatMoney(540, null)), findsOneWidget);
    expect(find.text('Milk delivery'), findsOneWidget);
    // Two sales since opening: 100 in all, 60 of it cash, so 40 by card.
    expect(find.text('Sales this shift'), findsOneWidget);
    expect(find.text('#12'), findsOneWidget);
    expect(find.text('#10'), findsNothing);
    expect(find.text(formatMoney(40, null)), findsOneWidget); // card sales
    expect(find.textContaining('2 h 5 min'), findsOneWidget);
  });

  testWidgets('closing shows expected, counted and the difference as typed',
      (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Close shift'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '530');
    await tester.pump();
    expect(find.text('Short by ${formatMoney(10, null)}'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '540');
    await tester.pump();
    expect(find.text('Matches exactly'), findsOneWidget);
  });
}
