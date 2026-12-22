import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/models/order.dart';
import 'package:wizard_pos/models/today_order.dart';
import 'package:wizard_pos/router/app_router.dart';
import 'package:wizard_pos/screens/today_orders_screen.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/auth_service.dart';
import 'package:wizard_pos/state/permission_service.dart';
import 'package:wizard_pos/utils/payment_label.dart';

class _Api extends ApiClient {
  _Api() : super(baseUrl: 'http://127.0.0.1:1');

  @override
  Future<TodayOrdersPage> getTodayOrders(String token,
          {bool wholeBranch = false, int page = 0, int size = 30}) async =>
      TodayOrdersPage([
        TodayOrder.fromJson({
          'orderId': '0193a000-0000-7000-8000-000000000001',
          'displayId': 41,
          'status': 'PAID',
          'total': 27.6,
          'currency': 'SAR',
          'paymentMethods': ['terminal'],
          'cashierName': 'Faisal Al-Mutairi',
        }),
        TodayOrder.fromJson({
          'orderId': '0193a000-0000-7000-8000-000000000002',
          'displayId': 40,
          'status': 'PAID',
          'total': 9.2,
          'currency': 'SAR',
          'paymentMethods': ['cash'],
        }),
      ], 2);

  @override
  Future<WahaOrder> getOrder(String orderId, {String? token}) async => WahaOrder.fromJson({
        'orderId': orderId,
        'status': 'PAID',
        'subtotal': 24.0,
        'tax': 3.6,
        'total': 27.6,
        'currency': 'SAR',
        'discountAmount': 2.4,
        'items': [
          {
            'productId': 1,
            'name': {'en': 'Caffè Latte', 'ar': 'لاتيه'},
            'quantity': 2,
            'unitPrice': 13.2,
            'lineTotal': 26.4,
            'discountAmount': 2.4,
            'offer': {'id': 3, 'name': 'Morning Coffee – 15% off hot drinks'},
          }
        ],
      });
}

Future<void> _pump(WidgetTester tester, Size size) async {
  SharedPreferences.setMockInitialValues({});
  await LocalPrefs.init();
  authService.token = 'TOK';
  permissionService.update({'PROCESS_ORDERS', 'CREATE_RETURNS'});
  addTearDown(() => permissionService.update({}));
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(Provider<ApiClient>.value(
    value: _Api(),
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('ar')],
      locale: const Locale('en'),
      navigatorKey: navigatorKey,
      onGenerateRoute: (s) => MaterialPageRoute(
          settings: s,
          builder: (_) => Scaffold(body: Text('route ${s.name} ${s.arguments}'))),
      home: const TodayOrdersScreen(),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  test('card terminals read as Card, like the admin', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final ar = lookupAppLocalizations(const Locale('ar'));
    expect(paymentProviderLabel('terminal', en), 'Card');
    expect(paymentProviderLabel('terminal', ar), 'بطاقة');
    expect(paymentProvidersLabel(['cash', 'terminal', 'card'], en), 'Cash + Card');
    expect(paymentProviderLabel('simulated', en), 'Online card');
  });

  testWidgets('wide: the list on the left, the first order open on the right',
      (tester) async {
    await _pump(tester, const Size(1280, 800));
    expect(find.textContaining('Card · Faisal Al-Mutairi'), findsOneWidget);
    expect(find.text('Caffè Latte'), findsOneWidget);
    expect(find.text('Morning Coffee – 15% off hot drinks'), findsOneWidget);
    expect(find.text('Print receipt'), findsOneWidget);

    await tester.tap(find.text('Return items'));
    await tester.pumpAndSettle();
    expect(find.text('route ${Routes.returns} 0193a000-0000-7000-8000-000000000001'),
        findsOneWidget);
  });

  testWidgets('narrow: tapping a row opens the order on its own page',
      (tester) async {
    await _pump(tester, const Size(600, 900));
    expect(find.text('Caffè Latte'), findsNothing);
    await tester.tap(find.text('#40'));
    await tester.pumpAndSettle();
    expect(find.text('Caffè Latte'), findsOneWidget);
  });
}
