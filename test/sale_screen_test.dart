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
import 'package:wizard_pos/models/shift.dart';
import 'package:wizard_pos/state/auth_service.dart';
import 'package:wizard_pos/state/order_flow_controller.dart';
import 'package:wizard_pos/state/permission_service.dart';
import 'package:wizard_pos/state/shift_service.dart';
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
      ChangeNotifierProvider.value(value: shiftService),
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

    await tester.enterText(find.descendant(of: find.byType(Dialog), matching: find.byType(TextField)), '24');
    await tester.tap(find.text('Set'));
    await tester.pumpAndSettle();
    expect(flow.cart.single.quantity, 24);
  });

  testWidgets('a quantity of zero or text is refused', (tester) async {
    final flow = await _pump(tester, const Size(500, 900));
    await tester.tap(find.text('1').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: find.byType(Dialog), matching: find.byType(TextField)), '0');
    await tester.tap(find.text('Set'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a whole number from 1 to 9999'), findsOneWidget);
    expect(flow.cart.single.quantity, 1);
  });

  testWidgets('wide screen puts the products on the left, the cart and Pay on the right',
      (tester) async {
    await _pump(tester, const Size(1280, 800));
    expect(find.text('Cola'), findsOneWidget);
    expect(find.text('Charge'), findsOneWidget);
    final search = tester.getTopLeft(find.byType(TextField).first);
    final cola = tester.getTopLeft(find.text('Cola'));
    final pay = tester.getTopLeft(find.text('Charge'));
    expect(cola.dx, greaterThan(search.dx + 400)); // cart is in the right panel
    expect(pay.dy, greaterThan(cola.dy)); // Pay sits under the items
  });

  testWidgets('narrow screen stacks the Pay button under the items',
      (tester) async {
    await _pump(tester, const Size(500, 900));
    final cola = tester.getTopLeft(find.text('Cola'));
    final pay = tester.getTopLeft(find.text('Charge'));
    expect(pay.dy, greaterThan(cola.dy));
  });

  testWidgets('no open shift: a banner offers to open one', (tester) async {
    permissionService.update({'CASH_DRAWER'});
    shiftService.setStatusForTest(const ShiftStatus(open: false));
    await _pump(tester, const Size(500, 900));
    expect(find.text('No shift is open'), findsOneWidget);
    expect(find.text('Open shift'), findsOneWidget);
    permissionService.update({});
    shiftService.clear();
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('a cashier without the drawer permission sees no shift banner',
      (tester) async {
    permissionService.update({});
    shiftService.setStatusForTest(const ShiftStatus(open: false));
    await _pump(tester, const Size(500, 900));
    expect(find.text('No shift is open'), findsNothing);
    shiftService.clear();
  });

  testWidgets('signing out with your own shift open asks first',
      (tester) async {
    permissionService.update({'CASH_DRAWER'});
    authService.token = 'T';
    shiftService.setStatusForTest(ShiftStatus.fromJson({
      'open': true,
      'mine': true,
      'shift': {
        'id': 1,
        'status': 'OPEN',
        'cashierId': 5,
        'openingFloat': 0,
        'expectedCash': 0,
      },
    }));
    await _pump(tester, const Size(500, 900));
    await tester.tap(find.byIcon(Icons.logout));
    await tester.pumpAndSettle();
    expect(find.text('Your shift is still open'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Your shift is still open'), findsNothing);
    permissionService.update({});
    shiftService.clear();
    authService.token = null;
    await tester.pump(const Duration(seconds: 30));
  });
}
