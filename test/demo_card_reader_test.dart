import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/models/cart_item.dart';
import 'package:wizard_pos/models/order.dart';
import 'package:wizard_pos/models/payment_method.dart';
import 'package:wizard_pos/models/quote.dart';
import 'package:wizard_pos/router/app_router.dart';
import 'package:wizard_pos/screens/cart_screen.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/auth_service.dart';
import 'package:wizard_pos/state/order_flow_controller.dart';
import 'package:wizard_pos/state/shift_service.dart';
import 'package:wizard_pos/state/store_config_service.dart';

import 'payment_recovery_test.dart' show FakeApi, orderJson;

/// A shop with a card reader that nobody taps.
class _CardApi extends FakeApi {
  final confirmed = <String>[];
  Map<String, Object?>? notes;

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
        'items': [
          {
            'productId': 7,
            'name': {'en': 'Cola'},
            'quantity': 1,
            'unitPrice': 13.7,
            'lineTotal': 13.7,
          }
        ],
      });

  @override
  Future<List<PaymentMethod>> getPaymentMethods(
          {required String mode, int? storeId, String? token}) async =>
      const [
        PaymentMethod(
            id: 2,
            key: 'card',
            displayName: {'en': 'Card', 'ar': 'بطاقة'},
            provider: 'TERMINAL',
            offlineCapable: false,
            sortOrder: 0),
      ];

  @override
  Future<TerminalSession> createTerminalSession(String orderId,
          {double? amount, String? token}) async =>
      const TerminalSession(id: 'ts1', amount: 13.7, status: 'PENDING');

  @override
  Future<void> confirmTerminalSession(String id,
      {required String authCode,
      Map<String, Object?>? notes,
      String? token}) async {
    confirmed.add(id);
    this.notes = notes;
    orderStatus = 'PAID';
  }

  @override
  Future<TerminalSession> getTerminalSession(String id, {String? token}) async =>
      TerminalSession(
          id: id,
          amount: 13.7,
          status: confirmed.contains(id) ? 'CONFIRMED' : 'PENDING');

  @override
  Future<WahaOrder> getOrder(String orderId, {String? token}) async =>
      WahaOrder.fromJson(orderJson(orderStatus));
}

Future<_CardApi> _pump(WidgetTester tester, {required bool demo}) async {
  SharedPreferences.setMockInitialValues({});
  await LocalPrefs.init();
  await LocalPrefs.setDemoCardReader(demo);
  authService.token = 'TOK';
  final api = _CardApi();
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
      supportedLocales: const [Locale('en')],
      locale: const Locale('en'),
      navigatorKey: navigatorKey,
      home: const CartScreen(),
    ),
  ));
  flow.restoreCart([
    CartItem(productId: 7, name: const {'en': 'Cola'}, quantity: 1)
  ]);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Charge'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Card').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Complete sale'));
  await tester.pump();
  await tester.pump();
  return api;
}

void main() {
  testWidgets('demo reader on: the card sale completes by itself',
      (tester) async {
    final api = await _pump(tester, demo: true);
    expect(find.text('Present the card on the reader'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(api.confirmed, ['ts1']);
    expect(api.notes?['demo'], true);
    expect(find.text('Present the card on the reader'), findsNothing);
  });

  testWidgets('demo reader off (the default): it waits for a real card',
      (tester) async {
    final api = await _pump(tester, demo: false);
    await tester.pump(const Duration(seconds: 10));
    expect(api.confirmed, isEmpty);
    expect(find.text('Present the card on the reader'), findsOneWidget);
    // Leave the dialog so no timers are left running.
    await tester.tap(find.text('Cancel this payment'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3)); // the last poll wakes and stops
  });
}
