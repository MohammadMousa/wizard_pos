import 'dart:convert';

import 'package:drift/drift.dart';

import '../models/category.dart';
import '../models/payment_method.dart';
import '../models/product.dart';
import '../models/product_page.dart';
import 'db/app_database.dart';
import 'sync/device_settings.dart';
import 'sync/feeds.dart';

/// Answers product, category and payment-method questions from the till's
/// saved copy. Used only when the server cannot be reached.
class LocalCatalog {
  final AppDatabase db;
  LocalCatalog(this.db);

  /// Every required feed has been pulled completely at least once.
  Future<bool> isReady() async {
    final rows = await db.select(db.syncState).get();
    final done = {for (final r in rows) r.feed: r.fullPullDone};
    if (!kRequiredFeeds.every((f) => done[f] == true)) return false;
    return await readDeviceSettings(db) != null;
  }

  Map<String, dynamic>? _obj(String? text) {
    if (text == null) return null;
    try {
      final d = jsonDecode(text);
      return d is Map<String, dynamic> ? d : null;
    } catch (_) {
      return null;
    }
  }

  bool _includeVat = true;

  // Shown prices follow the store's VAT setting, as the server's lists do.
  Product _toProduct(LocalProduct r) => Product(
        id: r.id,
        barcode: r.barcode ?? '',
        name: _obj(r.nameJson) ?? {},
        description: _obj(r.descriptionJson),
        price: double.tryParse(_includeVat ? r.priceWithVat : r.price) ?? 0,
        active: r.active,
        publicListed: r.isPublic,
        categoryId: r.categoryId,
        imageResourceId: r.imageResourceId,
        soldByWeight: r.soldByWeight,
      );

  Future<void> _load() async {
    _includeVat = (await readDeviceSettings(db))?.pricesIncludeVat ?? true;
  }

  Future<Product?> findByBarcode(String barcode) async {
    await _load();
    final bc = await (db.select(db.localBarcodes)
          ..where((t) => t.barcode.equals(barcode))
          ..limit(1))
        .getSingleOrNull();
    LocalProduct? row;
    if (bc != null) {
      row = await (db.select(db.localProducts)
            ..where((t) => t.id.equals(bc.productId)))
          .getSingleOrNull();
    }
    row ??= await (db.select(db.localProducts)
          ..where((t) => t.barcode.equals(barcode))
          ..limit(1))
        .getSingleOrNull();
    return row == null ? null : _toProduct(row);
  }

  Future<ProductPage> browse(
          {int? categoryId, int page = 0, int size = 50}) =>
      _page(
        where: 'is_public = 1 AND active = 1'
            '${categoryId != null ? ' AND category_id = ?' : ''}',
        args: [if (categoryId != null) Variable<int>(categoryId)],
        page: page,
        size: size,
      );

  Future<ProductPage> search(String q, {int page = 0, int size = 50}) {
    final like = '%${q.trim().toLowerCase()}%';
    return _page(
      where: 'is_public = 1 AND active = 1 AND '
          "(LOWER(json_extract(name_json, '\$.en')) LIKE ? "
          "OR LOWER(json_extract(name_json, '\$.ar')) LIKE ? "
          'OR barcode LIKE ?)',
      args: [
        Variable<String>(like),
        Variable<String>(like),
        Variable<String>(like)
      ],
      page: page,
      size: size,
    );
  }

  Future<ProductPage> _page({
    required String where,
    required List<Variable> args,
    required int page,
    required int size,
  }) async {
    await _load();
    final rows = await db
        .customSelect(
          'SELECT * FROM local_products WHERE $where '
          "ORDER BY LOWER(json_extract(name_json, '\$.en')), id LIMIT ? OFFSET ?",
          variables: [...args, Variable<int>(size + 1), Variable<int>(page * size)],
          readsFrom: {db.localProducts},
        )
        .map((r) => db.localProducts.map(r.data))
        .get();
    final hasMore = rows.length > size;
    final shown = hasMore ? rows.sublist(0, size) : rows;
    return ProductPage(
      products: [for (final r in shown) _toProduct(r)],
      page: page,
      size: size,
      hasMore: hasMore,
    );
  }

  Future<List<Category>> categories() async {
    final rows = await (db.select(db.localCategories)
          ..where((t) => t.isPublic.equals(true) & t.active.equals(true))
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.id)
          ]))
        .get();
    return [
      for (final r in rows)
        Category(
            id: r.id,
            name: _obj(r.nameJson) ?? {},
            imageResourceId: r.imageResourceId),
    ];
  }

  Future<Product?> productDetail(int id) async {
    await _load();
    final r = await (db.select(db.localProducts)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return r == null ? null : _toProduct(r);
  }

  /// Without a connection only cash can be taken.
  Future<List<PaymentMethod>> cashMethods() async {
    final methods = await db.select(db.localPaymentMethods).get();
    final stores = {
      for (final s in await db.select(db.localStorePaymentMethods).get())
        s.paymentMethodId: s
    };
    final out = <PaymentMethod>[];
    for (final m in methods) {
      if (!m.active || m.provider != 'CASH') continue;
      final s = stores[m.id];
      if (s != null && !s.active) continue;
      out.add(PaymentMethod(
        id: m.id,
        key: m.key,
        displayName: _obj(m.displayNameJson),
        provider: m.provider,
        offlineCapable: true,
        sortOrder: s?.sortOrder ?? m.sortOrder,
        paymentUrl: m.paymentUrl,
      ));
    }
    out.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return out;
  }
}
