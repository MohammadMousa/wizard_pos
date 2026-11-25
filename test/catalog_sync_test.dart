import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_pos/data/db/app_database.dart';
import 'package:wizard_pos/data/local_catalog.dart';
import 'package:wizard_pos/data/sync/catalog_sync.dart';

void main() {
  localReads();
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Map<String, dynamic> product(int id, String upd) => {
        'id': id,
        'name': {'en': 'P$id'},
        'price': '10.00',
        'priceWithVat': '11.40',
        'active': true,
        'public': true,
        'updatedAt': upd,
      };

  test('pulls pages, resumes and applies removals', () async {
    final calls = <String>[];
    Future<PullPage> fetch(String feed,
        {String? since, required int afterId, required int size}) async {
      calls.add('$feed:$afterId');
      if (feed == 'products') {
        return afterId == 0
            ? PullPage([product(1, 'a'), product(2, 'a')], false, 's1', 2)
            : PullPage([product(3, 'b')], true, 's2', 3);
      }
      return const PullPage([], true, null, 0);
    }

    var removalRound = 0;
    Future<(List<(String, int)>, bool, int, bool)> removals(
        {int? afterId, required int size}) async {
      removalRound++;
      // First ever call just records the position; later calls delete.
      return removalRound == 1
          ? (<(String, int)>[], true, 5, false)
          : ([('products', 2)], true, 6, false);
    }

    final sync = CatalogSync(db, fetch, removals);
    final changed = await sync.pull();
    expect(changed, 3);
    expect((await db.select(db.localProducts).get()).length, 3);

    await sync.pull(); // second run: removal of product 2 applies
    final ids = (await db.select(db.localProducts).get()).map((p) => p.id).toSet();
    expect(ids, {1, 3});
    final st = await (db.select(db.syncState)
          ..where((t) => t.feed.equals('products')))
        .getSingle();
    expect(st.fullPullDone, true);
  });
}

void localReads() {
  test('saved copy answers barcode, search, categories and cash methods', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await db.batch((b) {
      b.insert(
          db.localProducts,
          LocalProductsCompanion.insert(
              id: const Value(1),
              barcode: const Value('111'),
              nameJson: '{"en":"Milk","ar":"حليب"}',
              price: '10.00',
              priceWithVat: '11.40',
              active: true,
              isPublic: true,
              updatedAt: 'a'));
      b.insert(
          db.localBarcodes,
          LocalBarcodesCompanion.insert(
              id: const Value(1),
              productId: 1,
              barcode: '999',
              isPrimary: false,
              updatedAt: 'a'));
      b.insert(
          db.localPaymentMethods,
          LocalPaymentMethodsCompanion.insert(
              id: const Value(1),
              key: 'cash',
              provider: 'CASH',
              offlineCapable: true,
              active: true,
              sortOrder: 1,
              updatedAt: 'a'));
      b.insert(
          db.localPaymentMethods,
          LocalPaymentMethodsCompanion.insert(
              id: const Value(2),
              key: 'stripe',
              provider: 'REDIRECT',
              offlineCapable: false,
              active: true,
              sortOrder: 2,
              updatedAt: 'a'));
    });
    final c = LocalCatalog(db);
    expect((await c.findByBarcode('999'))!.name['en'], 'Milk');
    expect((await c.findByBarcode('111'))!.price, 11.4);
    expect(await c.findByBarcode('000'), isNull);
    expect((await c.search('mil')).products.length, 1);
    expect((await c.search('حل')).products.length, 1);
    expect((await c.browse()).products.length, 1);
    expect((await c.cashMethods()).map((m) => m.key), ['cash']);
    await db.close();
  });
}
