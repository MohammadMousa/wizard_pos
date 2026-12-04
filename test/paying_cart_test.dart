import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/models/cart_item.dart';
import 'package:wizard_pos/models/quote.dart';
import 'package:wizard_pos/router/app_router.dart';
import 'package:wizard_pos/screens/cart_screen.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/order_flow_controller.dart';
import 'package:wizard_pos/state/shift_service.dart';
import 'package:wizard_pos/state/store_config_service.dart';
import 'package:wizard_pos/widgets/cart_line_tile.dart';

import 'payment_recovery_test.dart' show FakeApi;

/// FakeApi plus a price for the cart: one Cola line, 15% off by an offer.
class _QuotingApi extends FakeApi {
  @override
  Future<Quote> quote(List<CartItem> items,
          {int? storeId,
          String? token,
          String? couponCode,
          double? discountPercent,
          String? username}) async =>
      Quote.fromJson({
        'subtotal': 11.9,
        'tax': 1.8,
        'total': 13.7,
        'discountAmount': 2.42,
        'items': [
          {
            'productId': 7,
            'name': {'en': 'Cola'},
            'quantity': 1,
            'unitPrice': 16.12,
            'lineTotal': 16.12,
            'discountAmount': 2.42,
            'offer': {'id': 1, 'name': 'Morning Coffee – 15% off hot drinks'},
          }
        ],
      });
}

Future<OrderFlowController> _pump(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  await LocalPrefs.init();
  final api = _QuotingApi();
  final flow = OrderFlowController(api);
  tester.view.physicalSize = const Size(1280, 800);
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
  flow.restoreCart([
    CartItem(productId: 7, name: const {'en': 'Cola', 'ar': 'كولا'}, quantity: 1)
  ]); // also asks the server for prices
  await tester.pumpAndSettle();
  return flow;
}

void main() {
  testWidgets('a discounted line names the offer that applied', (tester) async {
    await _pump(tester);
    expect(find.text('Morning Coffee – 15% off hot drinks'), findsOneWidget);
    expect(find.text('Before Discount'), findsNothing);
  });

  testWidgets('the cart stays on screen behind Payment, and comes back on Back',
      (tester) async {
    final flow = await _pump(tester);
    await tester.tap(find.text('Charge'));
    await tester.pumpAndSettle();

    expect(find.text('Payment'), findsWidgets); // the dialog is open
    expect(flow.cart, isEmpty); // the order holds the items now
    expect(find.text('Cola'), findsOneWidget); // …but the cart still shows them
    expect(find.text('Start a sale'), findsNothing);

    await tester.tap(find.text('Back to cart'));
    await tester.pumpAndSettle();
    expect(flow.cart.length, 1);
    expect(find.text('Cola'), findsOneWidget);
  });

  testWidgets('adding a line scrolls to it without cutting a line at the top',
      (tester) async {
    final flow = await _pump(tester);
    for (var n = 2; n <= 9; n++) {
      flow.lastTouchedProductId = 100 + n; // what adding a product sets
      flow.restoreCart([
        ...flow.cart,
        CartItem(productId: 100 + n, name: {'en': 'Item $n'}, quantity: 1),
      ]);
      await tester.pumpAndSettle();
    }
    final list = tester.getRect(find.byType(ListView).last);
    final shown = <String>[];
    for (final e in find.byType(CartLineTile).evaluate()) {
      final tile = e.widget as CartLineTile;
      final r = tester.getRect(find.byWidget(tile));
      if (r.bottom <= list.top + 0.5 || r.top >= list.bottom - 0.5) continue;
      // A line on screen is whole: not cut by the top or bottom edge.
      expect(r.top >= list.top - 0.5 && r.bottom <= list.bottom + 0.5, isTrue,
          reason: '${tile.item.name['en']} is cut: $r in $list');
      shown.add(tile.item.name['en'] as String);
    }
    expect(shown, contains('Item 9')); // the newest line is on screen
  });
}
