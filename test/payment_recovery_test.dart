import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/utils/money.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/models/cart_item.dart';
import 'package:wizard_pos/models/order.dart';
import 'package:wizard_pos/models/pay_result.dart';
import 'package:wizard_pos/models/payment_method.dart';
import 'package:wizard_pos/models/quote.dart';
import 'package:wizard_pos/router/app_router.dart';
import 'package:wizard_pos/screens/invoice_screen.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/api_exceptions.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/auth_service.dart';
import 'package:wizard_pos/state/order_flow_controller.dart';
import 'package:wizard_pos/state/store_config_service.dart';
import 'package:wizard_pos/utils/quantity.dart';

Map<String, dynamic> orderJson(String status) => {
      'orderId': 'o1',
      'status': status,
      'subtotal': 11.9,
      'tax': 1.8,
      'total': 13.7,
      'currency': 'SAR',
      'displayId': 42,
      'paymentMethod': status == 'PAID' ? 'cash' : null,
      'invoiceUrl': 'http://host/api/invoices/o1',
      'items': <dynamic>[],
    };

/// A scripted backend: no network, every answer is set by the test.
class FakeApi extends ApiClient {
  FakeApi() : super(baseUrl: 'http://127.0.0.1:1');

  String orderStatus = 'CREATED';
  Object? getOrderError; // thrown instead of answering
  Object? payError; // thrown instead of paying
  Object? cancelError;
  bool payMarksPaid =
      true; // the server took the payment even if the reply dies
  double? change;
  String? payToken;
  final cancelled = <String>[];
  int getOrderCalls = 0;

  @override
  Future<WahaOrder> getOrder(String orderId, {String? token}) async {
    getOrderCalls++;
    if (getOrderError != null) throw getOrderError!;
    return WahaOrder.fromJson(orderJson(orderStatus));
  }

  @override
  Future<List<PaymentMethod>> getPaymentMethods(
          {required String mode, int? storeId, String? token}) async =>
      const [
        PaymentMethod(
            id: 1,
            key: 'cash',
            displayName: {'en': 'Cash', 'ar': 'نقدي'},
            provider: 'CASH',
            offlineCapable: false,
            sortOrder: 0)
      ];

  @override
  Future<PayResult> pay(String orderId,
      {String? simulateOutcome,
      String? method,
      double? tendered,
      double? amount,
      int? customerId,
      String? token}) async {
    payToken = token;
    if (payError != null) {
      if (payMarksPaid) orderStatus = 'PAID';
      throw payError!;
    }
    orderStatus = 'PAID';
    return PayResult(
        paid: true,
        status: 'PAID',
        order: WahaOrder.fromJson(orderJson('PAID')),
        changeDue: change);
  }

  @override
  Future<WahaOrder> createOrder(String orderId, List<CartItem> items,
          {int? storeId,
          String? username,
          String? token,
          String? couponCode,
          double? discountPercent}) async =>
      WahaOrder.fromJson(orderJson('CREATED'));

  @override
  Future<Quote> quote(List<CartItem> items,
          {int? storeId,
          String? token,
          String? couponCode,
      double? discountPercent,
          String? username}) async =>
      Quote(subtotal: 1, tax: 0, total: 1, items: const []);

  @override
  Future<void> cancelOrder(String token, String orderId) async {
    if (cancelError != null) throw cancelError!;
    cancelled.add(orderId);
  }
}

late FakeApi api;
late OrderFlowController flow;

Future<void> pumpInvoice(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  await LocalPrefs.init();
  authService.token = 'TOK';
  authService.sessionStoreId = 3;
  api = FakeApi();
  flow = OrderFlowController(api);
  flow.orderId = 'o1';
  flow.order = WahaOrder.fromJson(orderJson('CREATED'));
  tester.view.physicalSize = const Size(700, 1400);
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
      supportedLocales: const [Locale('en')],
      locale: const Locale('en'),
      navigatorKey: navigatorKey,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const InvoiceScreen(orderId: 'o1'))),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('go'));
  await tester.pumpAndSettle();
}

Future<void> takeCash(WidgetTester tester) async {
  await tester.tap(find.text('Cash'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Take payment'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('cash: the cashier session is sent, change is shown twice',
      (tester) async {
    await pumpInvoice(tester);
    api.change = 6.3;
    await takeCash(tester);
    await tester.pumpAndSettle();
    expect(api.payToken, 'TOK');
    // 1) the blocking "give the customer" box
    expect(find.text('Change due'), findsOneWidget);
    expect(find.text('Give the customer ${formatMoney(6.3, 'SAR')}'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    // 2) the paid screen keeps it
    expect(find.text('Change given: '), findsOneWidget);
    expect(find.text('Paid with Cash'), findsOneWidget);
    expect(find.text('View invoice'), findsOneWidget);
    expect(find.text('Share Invoice'), findsOneWidget);
  });

  testWidgets('lost reply but the server took the money: shown as paid',
      (tester) async {
    await pumpInvoice(tester);
    api.payError = const NetworkException('timeout');
    api.payMarksPaid = true;
    await takeCash(tester);
    await tester.pumpAndSettle();
    expect(find.text('The payment went through.'), findsOneWidget);
    expect(find.text('Paid with Cash'), findsOneWidget);
  });

  testWidgets('lost reply and the server did not take it: back to choosing',
      (tester) async {
    await pumpInvoice(tester);
    api.payError = const NetworkException('timeout');
    api.payMarksPaid = false;
    await takeCash(tester);
    await tester.pumpAndSettle();
    expect(find.text('Payment not confirmed'), findsNothing);
    expect(find.text('Select Payment Method'), findsOneWidget);
    expect(find.text('Paid with Cash'), findsNothing);
  });

  testWidgets(
      'lost reply and the server cannot be asked: says so, no blind retry',
      (tester) async {
    await pumpInvoice(tester);
    api.payError = const NetworkException('timeout');
    api.payMarksPaid = false;
    api.getOrderError = const NetworkException('down');
    await takeCash(tester);
    await tester.pump(const Duration(seconds: 10)); // the three tries wait
    await tester.pumpAndSettle();
    expect(find.text('Payment not confirmed'), findsOneWidget);
    expect(find.text('Check again'), findsOneWidget);

    // The connection comes back and the order is found paid.
    api.getOrderError = null;
    api.orderStatus = 'PAID';
    await tester.tap(find.text('Check again'));
    await tester.pumpAndSettle();
    expect(find.text('Paid with Cash'), findsOneWidget);
  });

  testWidgets('already paid on the server: shown as paid, not as an error',
      (tester) async {
    await pumpInvoice(tester);
    api.payError = const OrderAlreadyPaidException(409, 'already paid');
    api.payMarksPaid = true;
    await takeCash(tester);
    await tester.pumpAndSettle();
    expect(find.text('already paid'), findsNothing);
    expect(find.text('Paid with Cash'), findsOneWidget);
  });

  group('going back from an unpaid sale', () {
    setUp(() {});

    testWidgets('Stay keeps the order and the payment choices', (tester) async {
      await pumpInvoice(tester);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Leave payment?'), findsOneWidget);
      await tester.tap(find.text('Stay'));
      await tester.pumpAndSettle();
      expect(find.text('Leave payment?'), findsNothing);
      expect(api.cancelled, isEmpty);
      expect(find.text('Select Payment Method'), findsOneWidget);
    });

    testWidgets('Back to cart cancels the unpaid order on the server',
        (tester) async {
      await pumpInvoice(tester);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to cart'));
      await tester.pumpAndSettle();
      expect(api.cancelled, ['o1']);
      expect(flow.orderId, isNull);
      expect(find.text('Select Payment Method'), findsNothing);
      expect(find.text('go'), findsOneWidget); // back on the previous screen
    });

    testWidgets('paid in the meantime: not cancelled, shows as paid',
        (tester) async {
      await pumpInvoice(tester);
      api.cancelError = const OrderAlreadyPaidException(409, 'paid');
      api.orderStatus = 'PAID';
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to cart'));
      await tester.pumpAndSettle();
      expect(
          find.text(
              'This order has just been paid, so it cannot be cancelled.'),
          findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(flow.orderId, 'o1', reason: 'the cart must not be restored');
      expect(find.text('Paid with Cash'), findsOneWidget);
    });

    testWidgets('server unreachable: stays, nothing lost', (tester) async {
      await pumpInvoice(tester);
      api.cancelError = const NetworkException('down');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to cart'));
      await tester.pumpAndSettle();
      expect(
          find.text(
              'Could not cancel the order. Check the connection and try again.'),
          findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(flow.orderId, 'o1');
      expect(find.text('Select Payment Method'), findsOneWidget);
    });
  });

  test('reopening the cart gives back the same items and coupon', () async {
    SharedPreferences.setMockInitialValues({});
    await LocalPrefs.init();
    authService.token = 'TOK';
    authService.sessionStoreId = 3;
    final fake = FakeApi();
    final flow = OrderFlowController(fake);
    flow.cart
        .add(CartItem(productId: 7, name: const {'en': 'Cola'}, quantity: 3));
    flow.cart
        .add(CartItem(productId: 8, name: const {'en': 'Milk'}, quantity: 1));
    flow.couponCode = 'WELCOME';
    await flow.checkout();
    expect(flow.cart, isEmpty);
    expect(flow.orderId, isNotNull);
    final id = flow.orderId!;

    await flow.reopenCart();

    expect(fake.cancelled, [id]);
    expect(
        flow.cart.map((c) => '${c.productId}x${formatQuantity(c.quantity)}'), ['7x3', '8x1']);
    expect(flow.couponCode, 'WELCOME');
    expect(flow.orderId, isNull);
    expect(flow.order, isNull);
  });

  test('if the order was paid meanwhile the cart stays empty', () async {
    SharedPreferences.setMockInitialValues({});
    await LocalPrefs.init();
    authService.token = 'TOK';
    authService.sessionStoreId = 3;
    final fake = FakeApi()
      ..cancelError = const OrderAlreadyPaidException(409, 'paid');
    final flow = OrderFlowController(fake);
    flow.cart
        .add(CartItem(productId: 7, name: const {'en': 'Cola'}, quantity: 3));
    await flow.checkout();
    await expectLater(
        flow.reopenCart(), throwsA(isA<OrderAlreadyPaidException>()));
    expect(flow.cart, isEmpty, reason: 'would sell the same goods twice');
    expect(flow.orderId, isNotNull);
  });
}
