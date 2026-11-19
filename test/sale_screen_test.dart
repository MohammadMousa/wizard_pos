import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/models/cart_item.dart';
import 'package:wizard_pos/router/app_router.dart';
import 'package:wizard_pos/screens/cart_screen.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/order_flow_controller.dart';
import 'package:wizard_pos/state/store_config_service.dart';

Future<OrderFlowController> _pump(WidgetTester tester, Size size) async {
  SharedPreferences.setMockInitialValues({});
  await LocalPrefs.init();
  final api = ApiClient(baseUrl: 'http://127.0.0.1:1');
  final flow = OrderFlowController(api);
  flow.cart.add(CartItem(
      productId: 7, name: const {'en': 'Cola', 'ar': 'كولا'}, quantity: 1));
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: api),
      ChangeNotifierProvider<OrderFlowController>.value(value: flow),
      ChangeNotifierProvider.value(value: storeConfigService),
    ],
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('ar')],
      locale: const Locale('en'),
      navigatorKey: navigatorKey,
      home: const CartScreen(),
    ),
  ));
  await tester.pump();
  return flow;
}

void main() {
  testWidgets('tapping the quantity lets the cashier type it', (tester) async {
    final flow = await _pump(tester, const Size(500, 900));
    expect(find.text('Cola'), findsOneWidget);

    await tester.tap(find.text('1').first);
    await tester.pumpAndSettle();
    expect(find.text('Quantity'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '24');
    await tester.tap(find.text('Set'));
    await tester.pumpAndSettle();
    expect(flow.cart.single.quantity, 24);
  });

  testWidgets('a quantity of zero or text is refused', (tester) async {
    final flow = await _pump(tester, const Size(500, 900));
    await tester.tap(find.text('1').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0');
    await tester.tap(find.text('Set'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a whole number from 1 to 9999'), findsOneWidget);
    expect(flow.cart.single.quantity, 1);
  });

  testWidgets('wide screen shows the items and the Pay button side by side',
      (tester) async {
    await _pump(tester, const Size(1280, 800));
    expect(find.text('Cola'), findsOneWidget);
    expect(find.text('Pay'), findsOneWidget);
    final cola = tester.getTopLeft(find.text('Cola'));
    final pay = tester.getTopLeft(find.text('Pay'));
    expect(pay.dx, greaterThan(cola.dx + 400));
  });

  testWidgets('narrow screen stacks the Pay button under the items',
      (tester) async {
    await _pump(tester, const Size(500, 900));
    final cola = tester.getTopLeft(find.text('Cola'));
    final pay = tester.getTopLeft(find.text('Pay'));
    expect(pay.dy, greaterThan(cola.dy));
  });
}
