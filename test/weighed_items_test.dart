import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/models/cart_item.dart';
import 'package:wizard_pos/models/product.dart';
import 'package:wizard_pos/models/quote.dart';
import 'package:wizard_pos/router/app_router.dart';
import 'package:wizard_pos/screens/cart_screen.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/auth_service.dart';
import 'package:wizard_pos/state/order_flow_controller.dart';
import 'package:wizard_pos/state/shift_service.dart';
import 'package:wizard_pos/state/store_config_service.dart';
import 'package:wizard_pos/utils/quantity.dart';
import 'package:wizard_pos/widgets/weight_dialog.dart';

Product cheese({bool weighed = true}) => Product(
    id: 8,
    barcode: '6282',
    name: const {'en': 'Cheese', 'ar': 'جبنة'},
    price: 20,
    active: true,
    soldByWeight: weighed);

/// Records what the app sends; answers every quote with one line.
class FakeApi extends ApiClient {
  FakeApi() : super(baseUrl: 'http://127.0.0.1:1');
  final quoted = <List<Map<String, dynamic>>>[];

  @override
  Future<Quote> quote(List<CartItem> items,
      {int? storeId, String? token, String? couponCode,
      double? discountPercent, String? username}) async {
    quoted.add([for (final i in items) i.toOrderLine()]);
    return Quote(
      subtotal: 15,
      tax: 2.25,
      total: 17.25,
      items: [
        for (final i in items)
          QuoteLine(
              productId: i.productId,
              name: i.name,
              quantity: i.quantity,
              unitPrice: 20,
              lineTotal: 20 * i.quantity)
      ],
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Adding to the cart plays a sound; there is no audio plugin in a test.
  setUpAll(() {
    for (final name in ['xyz.luan/audioplayers.global', 'xyz.luan/audioplayers']) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (call) async => null);
    }
  });

  group('quantity helpers', () {
    test('formatting drops trailing zeros', () {
      expect(formatQuantity(2), '2');
      expect(formatQuantity(0.75), '0.75');
      expect(formatQuantity(1.5), '1.5');
      expect(formatQuantity(0.1 + 0.2), '0.3');
      expect(formatQuantity(1.2345), '1.235');
    });

    test('an order line sends whole numbers as integers', () {
      expect(orderQuantity(3), isA<int>());
      expect(orderQuantity(3), 3);
      expect(orderQuantity(0.75), 0.75);
      expect(orderQuantity(0.1 + 0.2), 0.3);
    });

    test('typed weights: comma or dot, three decimals, 0.001 to 9999.999', () {
      expect(parseWeight('0.75'), 0.75);
      expect(parseWeight('1,250'), 1.25);
      expect(parseWeight(' 2 '), 2);
      expect(parseWeight('0.0004'), isNull);
      expect(parseWeight('0'), isNull);
      expect(parseWeight('-1'), isNull);
      expect(parseWeight('10000'), isNull);
      expect(parseWeight('abc'), isNull);
      expect(parseWeight(''), isNull);
    });

    test('a product knows whether it is sold by weight', () {
      final p = Product.fromJson({
        'id': 1,
        'barcode': 'x',
        'name': {'en': 'x'},
        'price': 1,
        'soldByWeight': true,
      });
      expect(p.soldByWeight, isTrue);
      final q = Product.fromJson(
          {'id': 2, 'barcode': 'y', 'name': {'en': 'y'}, 'price': 1});
      expect(q.soldByWeight, isFalse);
    });

    test('a quote line keeps decimal weights', () {
      final l = QuoteLine.fromJson({
        'productId': 8,
        'name': {'en': 'Cheese'},
        'quantity': 0.75,
        'unitPrice': 20,
        'lineTotal': 15,
      });
      expect(l.quantity, 0.75);
    });
  });

  group('adding to the cart', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await LocalPrefs.init();
      authService.token = 'T';
      authService.sessionStoreId = 3;
    });

    test('a weighed product asks for the weight and keeps it', () async {
      final api = FakeApi();
      final flow = OrderFlowController(api);
      var asked = 0;
      await flow.addProduct(cheese(), askWeight: (p) async {
        asked++;
        return 0.75;
      });
      expect(asked, 1);
      expect(flow.cart.single.quantity, 0.75);
      expect(flow.cart.single.soldByWeight, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(api.quoted.last.single['quantity'], 0.75,
          reason: 'the server gets the real weight');
    });

    test('more of the same weighed product adds weight to the line', () async {
      final flow = OrderFlowController(FakeApi());
      await flow.addProduct(cheese(), askWeight: (p) async => 0.75);
      await flow.addProduct(cheese(), askWeight: (p) async => 0.5);
      expect(flow.cart, hasLength(1));
      expect(flow.cart.single.quantity, 1.25);
    });

    test('cancelling the weight adds nothing', () async {
      final flow = OrderFlowController(FakeApi());
      await flow.addProduct(cheese(), askWeight: (p) async => null);
      expect(flow.cart, isEmpty);
    });

    test('ordinary goods never ask for a weight', () async {
      final flow = OrderFlowController(FakeApi());
      var asked = 0;
      await flow.addProduct(cheese(weighed: false), askWeight: (p) async {
        asked++;
        return 9;
      });
      expect(asked, 0);
      expect(flow.cart.single.quantity, 1);
      await flow.addProduct(cheese(weighed: false));
      expect(flow.cart.single.quantity, 2);
      expect(flow.cart.single.toOrderLine()['quantity'], isA<int>());
    });

    test('changing a weight keeps three decimals', () async {
      final flow = OrderFlowController(FakeApi());
      await flow.addProduct(cheese(), askWeight: (p) async => 1);
      await flow.updateQuantity(8, 0.6666);
      expect(flow.cart.single.quantity, 0.667);
    });
  });

  group('screens', () {
    Future<void> pumpWidget(WidgetTester tester, Widget child) async {
      tester.view.physicalSize = const Size(700, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        locale: const Locale('en'),
        navigatorKey: navigatorKey,
        home: child,
      ));
    }

    testWidgets('the weight dialog refuses a bad weight and accepts a good one',
        (tester) async {
      double? result = -1;
      await pumpWidget(
          tester,
          Builder(
              builder: (context) => TextButton(
                  onPressed: () async => result = await showWeightDialog(context,
                      productName: 'Cheese', priceNote: '20.00 per kg'),
                  child: const Text('open'))));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Cheese'), findsOneWidget);
      expect(find.text('20.00 per kg'), findsOneWidget);

      await tester.enterText(find.descendant(of: find.byType(Dialog), matching: find.byType(TextField)), '0');
      await tester.tap(find.text('Add'));
      await tester.pump();
      expect(find.text('Enter a weight from 0.001 to 9999.999'), findsOneWidget);

      await tester.enterText(find.descendant(of: find.byType(Dialog), matching: find.byType(TextField)), '0,75');
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(result, 0.75);
    });

    testWidgets('a weighed line in the cart shows kg and can be retyped',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await LocalPrefs.init();
      final api = FakeApi();
      final flow = OrderFlowController(api);
      flow.cart.add(CartItem(
          productId: 8,
          name: const {'en': 'Cheese'},
          quantity: 0.75,
          soldByWeight: true));
      flow.cart.add(
          CartItem(productId: 7, name: const {'en': 'Cola'}, quantity: 2));
      await pumpWidget(
          tester,
          MultiProvider(
            providers: [
              Provider<ApiClient>.value(value: api),
              ChangeNotifierProvider<OrderFlowController>.value(value: flow),
              ChangeNotifierProvider.value(value: storeConfigService),
              ChangeNotifierProvider.value(value: shiftService),
            ],
            child: const CartScreen(),
          ));
      await tester.pump();

      expect(find.text('0.75 kg'), findsOneWidget);
      // the pieces line keeps its stepper
      expect(find.text('2'), findsWidgets);

      await tester.tap(find.text('0.75 kg'));
      await tester.pumpAndSettle();
      expect(find.text('Weight'), findsOneWidget);
      await tester.enterText(find.descendant(of: find.byType(Dialog), matching: find.byType(TextField)), '1.2');
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(flow.cart.first.quantity, 1.2);
      expect(find.text('1.2 kg'), findsOneWidget);
    });
  });
}
