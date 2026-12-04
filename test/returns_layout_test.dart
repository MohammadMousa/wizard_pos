import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/screens/returns_screen.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/state/auth_service.dart';

import 'package:wizard_pos/models/today_order.dart';

import 'returns_test.dart' show FakeApi;

/// FakeApi plus today's receipts: none on this till, two in the branch.
class _ReceiptsApi extends FakeApi {
  final scopes = <bool>[];

  @override
  Future<TodayOrdersPage> getTodayOrders(String token,
      {bool wholeBranch = false, int page = 0, int size = 30}) async {
    scopes.add(wholeBranch);
    if (!wholeBranch) return const TodayOrdersPage([], 0);
    TodayOrder o(int n, String id, String status) => TodayOrder.fromJson({
          'orderId': id,
          'displayId': n,
          'status': status,
          'total': 27.6,
          'currency': 'SAR',
          'paymentMethods': ['terminal'],
          'itemCount': 3,
        });
    return TodayOrdersPage([
      o(42, '0193a000-0000-7000-8000-000000000042', 'PAID'),
      o(41, '0193a000-0000-7000-8000-000000000041', 'CANCELLED'),
    ], 2);
  }
}

Future<void> _pump(WidgetTester tester, {String? orderId, ApiClient? api}) async {
  authService.token = 'TOK';
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(Provider<ApiClient>.value(
    value: api ?? FakeApi(),
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      locale: const Locale('en'),
      home: ReturnsScreen(orderId: orderId),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('wide: nothing found yet shows the search and a hint',
      (tester) async {
    await _pump(tester);
    expect(find.text('Scan the receipt code or type the invoice number'),
        findsOneWidget);
    expect(find.text('Scan the receipt or find the invoice to see what can be returned.'),
        findsOneWidget);
  });

  testWidgets('wide: an order given from the orders list opens on the right',
      (tester) async {
    await _pump(tester, orderId: '0193a000-0000-7000-8000-000000000001');
    final search =
        tester.getCenter(find.text('Scan the receipt code or type the invoice number'));
    final lines = tester.getCenter(find.text('Cola'));
    expect(lines.dx, greaterThan(search.dx + 200));
    expect(find.text('Refunded in cash'), findsOneWidget);
    expect(find.text('Refund'), findsOneWidget);
  });

  testWidgets('wide: today\u2019s paid receipts are listed under the search',
      (tester) async {
    final api = _ReceiptsApi();
    await _pump(tester, api: api);
    // None on this till, so the whole branch is shown.
    expect(api.scopes, [false, true]);
    expect(find.text("Today's receipts (whole branch)"), findsOneWidget);
    expect(find.text('#42'), findsOneWidget);
    expect(find.text('#41'), findsNothing); // not paid
    expect(find.textContaining('Card · 3 items'), findsOneWidget);

    await tester.tap(find.text('#42'));
    await tester.pumpAndSettle();
    expect(find.text('Cola'), findsOneWidget); // opened on the right
  });
}
