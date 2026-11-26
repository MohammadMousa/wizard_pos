import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/data/db/app_database.dart';
import 'package:wizard_pos/data/orders/local_order_service.dart';
import 'package:wizard_pos/data/orders/order_push_service.dart';
import 'package:wizard_pos/data/orders/pricing.dart';
import 'package:wizard_pos/data/sync/device_settings.dart';
import 'package:wizard_pos/models/cart_item.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/order_flow_controller.dart';
import 'package:wizard_pos/state/store_config_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalPrefs.init();
    storeConfigService.setStoreId(1, persist: false);
  });

  group('offline pricing with a cashier discount', () {
    test('shares the discount over the lines, then taxes each line', () {
      final p = priceCart(const [
        PricingInput(1, '2', '10.00'),
        PricingInput(2, '1', '3.33'),
      ], vatRate: '0.14', discountPercent: '10');
      expect(p.discount, '2.33');
      expect([for (final l in p.lines) l.net], ['18.00', '3.00']);
      expect([for (final l in p.lines) l.tax], ['2.52', '0.42']);
      expect([p.subtotal, p.tax, p.total], ['21.00', '2.94', '23.94']);
    });

    test('a leftover cent comes off the first of the largest lines', () {
      final p = priceCart(const [
        PricingInput(1, '1', '0.35'),
        PricingInput(2, '1', '0.35'),
        PricingInput(3, '1', '0.35'),
      ], vatRate: '0', discountPercent: '10');
      expect(p.discount, '0.11');
      expect([for (final l in p.lines) l.net], ['0.32', '0.31', '0.31']);
      expect(p.total, '0.94');
    });

    test('half-percent steps round half-up', () {
      final p = priceCart(const [PricingInput(1, '0.5', '2.01')],
          vatRate: '0', discountPercent: '7.5');
      // gross 1.005 -> 1.01, 7.5 % = 0.07575 -> 0.08
      expect([p.discount, p.total], ['0.08', '0.93']);
    });

    test('the sale is saved with the percent and sent with it', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await saveDeviceSettings(db, {
        'terminalId': 2, 'terminalNo': 2, 'storeId': 1, 'organizationId': 1,
        'currency': 'EGP', 'vatRate': '0.14', 'pricesIncludeVat': true,
        'shortCode': 'WZ', 'lastReferenceSerial': 0,
      });
      await db.into(db.localProducts).insert(LocalProductsCompanion.insert(
          id: const Value(1), nameJson: '{"en":"Milk"}', price: '10.00',
          priceWithVat: '11.40', active: true, isPublic: true, updatedAt: 'a'));
      final cart = [CartItem(productId: 1, name: {'en': 'Milk'}, quantity: 2)];
      final svc = LocalOrderService(db);

      final q = await svc.quote(cart, discountPercent: 10);
      expect(q.total, 20.52);
      expect(q.discountAmount, 2.28); // with VAT, as the till shows prices
      expect(q.items.single.lineTotal, 22.8);
      expect(q.items.single.discountAmount, 2.28);
      expect(q.manualDiscount!.percent, 10);

      final order = await svc.createOrder('o1', cart, discountPercent: 10);
      expect(order.total, 20.52);
      await svc.payCash('o1');
      Map<String, dynamic>? sent;
      final client = MockClient((r) async {
        sent = jsonDecode(r.body) as Map<String, dynamic>;
        return http.Response('{"displayId":1}', 200);
      });
      await OrderPushService(db, client: client).run('http://x', 't');
      expect(sent!['manualDiscountPercent'], 10);
      expect(sent!['subtotalAmount'], 18);
      expect(sent!['totalAmount'], 20.52);
      expect((sent!['items'] as List).single['unitPrice'], 10);
    });
  });

  test('an existing till database gains the discount columns', () async {
    final dir = Directory.systemTemp.createTempSync('wz_db');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/till.db');
    var db = AppDatabase(NativeDatabase(file));
    await db.customStatement('ALTER TABLE local_orders DROP COLUMN discount_percent');
    await db.customStatement('ALTER TABLE local_orders DROP COLUMN discount_amount');
    await db.customStatement('PRAGMA user_version = 3');
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final cols = await db.customSelect('PRAGMA table_info(local_orders)').get();
    expect(cols.map((r) => r.read<String>('name')),
        containsAll(['discount_percent', 'discount_amount']));
  });

  group('online', () {
    ApiClient api(List<Map<String, dynamic>> bodies,
            {String? refuse, int status = 403}) =>
        ApiClient(
            baseUrl: 'http://x',
            httpClient: MockClient((r) async {
              final body = jsonDecode(r.body) as Map<String, dynamic>;
              bodies.add(body);
              if (refuse != null && body['manualDiscountPercent'] != null) {
                return http.Response(
                    jsonEncode({'error': refuse, 'message': 'no'}), status);
              }
              return http.Response(
                  jsonEncode({
                    'subtotal': 9, 'tax': 0, 'total': 9, 'items': [],
                    'discountAmount': 1,
                    'manualDiscount': {'percent': 10, 'amount': 1},
                  }),
                  200);
            }));
    OrderFlowController flowWith(ApiClient a) => OrderFlowController(a)
      ..cart.add(CartItem(productId: 1, name: {'en': 'A'}, quantity: 1));

    test('the percent goes with the price request', () async {
      final bodies = <Map<String, dynamic>>[];
      final flow = flowWith(api(bodies));
      expect(await flow.setDiscount(10), isNull);
      expect(bodies.single['manualDiscountPercent'], 10);
      expect(flow.quote!.manualDiscount!.amount, 1);
    });

    for (final (code, status) in [
      ('DISCOUNT_NOT_ALLOWED', 403),
      ('DISCOUNT_ABOVE_LIMIT', 422),
      ('ORDER_TOTAL_NOT_POSITIVE', 422),
    ]) {
      test('$code drops the discount and prices again', () async {
        final bodies = <Map<String, dynamic>>[];
        final flow = flowWith(api(bodies, refuse: code, status: status));
        expect(await flow.setDiscount(10), code);
        expect(flow.discountPercent, isNull);
        expect(bodies.length, 2);
        expect(bodies.last.containsKey('manualDiscountPercent'), isFalse);
        expect(flow.lastError, isNull);
      });
    }

    test('clearing the cart forgets the discount', () async {
      final flow = flowWith(api([]));
      await flow.setDiscount(5);
      flow.clearCart();
      expect(flow.discountPercent, isNull);
    });
  });
}
