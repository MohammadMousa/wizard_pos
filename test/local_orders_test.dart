import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_pos/data/db/app_database.dart';
import 'package:wizard_pos/data/orders/local_order_service.dart';
import 'package:wizard_pos/data/orders/order_push_service.dart';
import 'package:wizard_pos/data/sync/device_settings.dart';
import 'package:wizard_pos/models/cart_item.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:http/testing.dart';

void main() {
  late AppDatabase db;
  late LocalOrderService svc;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalPrefs.init();
    db = AppDatabase(NativeDatabase.memory());
    svc = LocalOrderService(db);
    await saveDeviceSettings(db, {
      'terminalId': 2,
      'terminalNo': 2,
      'storeId': 1,
      'organizationId': 1,
      'currency': 'EGP',
      'vatRate': '0.14',
      'pricesIncludeVat': true,
      'shortCode': 'WZ',
      'lastReferenceSerial': 5,
    });
    await db.into(db.localProducts).insert(LocalProductsCompanion.insert(
        id: const Value(1),
        nameJson: '{"en":"Milk"}',
        price: '10.00',
        priceWithVat: '11.40',
        active: true,
        isPublic: true,
        updatedAt: 'a'));
  });
  tearDown(() => db.close());

  CartItem item(num q) => CartItem(productId: 1, name: {'en': 'Milk'}, quantity: q);

  test('prices, saves, takes cash in parts and queues the sale', () async {
    final q = await svc.quote([item(2)]);
    expect(q.subtotal, 20.0);
    expect(q.tax, 2.8);
    expect(q.total, 22.8);

    final o = await svc.createOrder('o1', [item(2)]);
    expect(o.orderReference, 'WZ-02-0006');
    expect(o.status, 'CREATED');

    final part = await svc.payCash('o1', tendered: 10, amount: 10);
    expect(part.status, 'PARTIAL');
    expect(part.remaining, 12.8);
    expect(part.changeDue, 0);

    final last = await svc.payCash('o1', tendered: 20);
    expect(last.paid, true);
    expect(last.changeDue, 7.2);
    final st = await (db.select(db.localOrders)).getSingle();
    expect(st.syncState, 'PENDING');
    expect(() => svc.cancel('o1'), throwsA(anything));
  });

  test('an unpaid sale can be handed to the server, one with cash taken cannot',
      () async {
    await svc.createOrder('a1', [item(2)], username: 'sam');
    final sale = await svc.forServer('a1');
    expect(sale!.items.single.productId, 1);
    expect(sale.items.single.quantity, 2);
    expect(sale.username, 'sam');
    await svc.createOrder('a2', [item(1)]);
    await svc.payCash('a2', amount: 5, tendered: 5);
    expect(await svc.forServer('a2') == null, true);
  });

  test('push marks accepted sales SYNCED and refused ones DEAD', () async {
    await svc.createOrder('o1', [item(1)]);
    await svc.payCash('o1');
    final ok = MockClient((r) async =>
        http.Response('{"result":"CREATED","displayId":77}', 200));
    var run = await OrderPushService(db, client: ok).run('http://x', 't');
    expect(run.sent, 1);
    var row = await db.select(db.localOrders).getSingle();
    expect(row.syncState, 'SYNCED');
    expect(row.displayId, 77);

    await svc.createOrder('o2', [item(1)]);
    await svc.payCash('o2');
    final bad = MockClient((r) async => http.Response(
        '{"error":"TOTALS_MISMATCH","message":"x","retryable":false}', 422));
    run = await OrderPushService(db, client: bad).run('http://x', 't');
    expect(run.rejected, 1);
    row = await (db.select(db.localOrders)..where((t) => t.orderId.equals('o2'))).getSingle();
    expect(row.syncState, 'DEAD');

    await svc.createOrder('o3', [item(1)]);
    await svc.payCash('o3');
    final busy = MockClient((r) async => http.Response('', 503));
    run = await OrderPushService(db, client: busy).run('http://x', 't');
    expect(run.retryLater, 1);
    row = await (db.select(db.localOrders)..where((t) => t.orderId.equals('o3'))).getSingle();
    expect(row.syncState, 'PENDING');
    expect(row.attempts, 1);
  });
}
