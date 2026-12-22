import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../models/cart_item.dart';
import '../../models/order.dart';
import '../../models/pay_result.dart';
import '../../models/quote.dart';
import '../../services/api_exceptions.dart';
import '../db/app_database.dart';
import '../sync/device_settings.dart';
import 'decimal.dart';
import 'order_reference.dart';
import 'pricing.dart';

/// Sales made on the till while the server could not be reached: pricing,
/// saving, cash payments and the order reference. Everything is saved in the
/// local database first; sending to the server is [OrderPushService]'s job.
class LocalOrderService {
  final AppDatabase db;
  LocalOrderService(this.db);

  static const _uuid = Uuid();

  Future<DeviceSetting> _settings() async {
    final s = await readDeviceSettings(db);
    if (s == null) throw StateError('Till settings are not saved yet');
    return s;
  }

  Future<bool> isLocal(String orderId) async =>
      (await (db.select(db.localOrders)..where((t) => t.orderId.equals(orderId)))
              .getSingleOrNull()) !=
      null;

  /// 10.0 -> "10", 7.5 -> "7.5": the percent as the server reads it.
  static String? _percentText(double? p) =>
      p == null || p <= 0 ? null : quantityText(double.parse(p.toStringAsFixed(2)));

  Future<PricedCart> _price(List<CartItem> cart, DeviceSetting s,
      {String? discountPercent}) async {
    final ids = [for (final c in cart) c.productId];
    final rows = await (db.select(db.localProducts)..where((t) => t.id.isIn(ids))).get();
    final byId = {for (final r in rows) r.id: r};
    return priceCart([
      for (final c in cart)
        PricingInput(
          c.productId,
          quantityText(c.baseQuantity),
          (byId[c.productId] ??
                  (throw ProductNotSellableException(
                      409, 'Product ${c.productId} is not in the saved catalogue')))
              .price,
        ),
    ], vatRate: s.vatRate, discountPercent: discountPercent);
  }

  Future<Quote> quote(List<CartItem> cart, {double? discountPercent}) async {
    final s = await _settings();
    final percent = _percentText(discountPercent);
    final priced = await _price(cart, s, discountPercent: percent);
    // Each line as it was before the discount, so the screen can show both.
    final before =
        percent == null ? priced : await _price(cart, s);
    double sum(PricedLine l) =>
        double.parse((Dec.parse(l.net) + Dec.parse(l.tax)).toFixed(2));
    double cents(double v) => double.parse(v.toStringAsFixed(2));
    final taken = percent == null
        ? 0.0
        : cents(double.parse(before.total) - double.parse(priced.total));
    return Quote(
      subtotal: double.parse(priced.subtotal),
      tax: double.parse(priced.tax),
      total: double.parse(priced.total),
      discountAmount: taken,
      manualDiscount: percent == null
          ? null
          : ManualDiscount(percent: double.parse(percent), amount: taken),
      items: [
        for (var i = 0; i < cart.length; i++)
          QuoteLine(
            productId: cart[i].productId,
            name: cart[i].name,
            quantity: cart[i].baseQuantity,
            unitPrice: await _displayUnit(cart[i].productId, s),
            lineTotal: sum(before.lines[i]),
            discountAmount: cents(sum(before.lines[i]) - sum(priced.lines[i])),
          ),
      ],
    );
  }

  Future<double> _displayUnit(int productId, DeviceSetting s) async {
    final r = await (db.select(db.localProducts)..where((t) => t.id.equals(productId)))
        .getSingle();
    return double.parse(s.pricesIncludeVat ? r.priceWithVat : r.price);
  }

  Future<String> _nextReference(DeviceSetting s) async {
    final row = await (db.select(db.referenceCounter)..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    final serial = nextSerial(row?.lastSerial ?? s.lastReferenceSerial);
    await db.into(db.referenceCounter).insertOnConflictUpdate(
        ReferenceCounterCompanion(id: const Value(1), lastSerial: Value(serial)));
    return buildReference(
        shortCode: s.shortCode,
        storeId: s.storeId,
        deviceNo: s.terminalNo,
        serial: serial);
  }

  Future<WahaOrder> createOrder(String orderId, List<CartItem> cart,
      {String? username, double? discountPercent}) async {
    final s = await _settings();
    final existing = await getOrder(orderId);
    if (existing != null) return existing;
    final percent = _percentText(discountPercent);
    final priced = await _price(cart, s, discountPercent: percent);
    final ref = await _nextReference(s);
    final now = DateTime.now().toUtc().toIso8601String();
    await db.transaction(() async {
      await db.into(db.localOrders).insert(LocalOrdersCompanion.insert(
            orderId: orderId,
            orderReference: ref,
            storeId: s.storeId,
            username: Value((username ?? '').isEmpty ? null : username),
            status: 'CREATED',
            currency: s.currency,
            taxRate: s.vatRate,
            subtotalAmount: priced.subtotal,
            taxAmount: priced.tax,
            totalAmount: priced.total,
            discountPercent: Value(percent),
            discountAmount: Value(percent == null ? null : priced.discount),
            createdAt: now,
          ));
      for (var i = 0; i < priced.lines.length; i++) {
        final l = priced.lines[i];
        final r = await (db.select(db.localProducts)
              ..where((t) => t.id.equals(l.productId)))
            .getSingle();
        await db.into(db.localOrderItems).insert(LocalOrderItemsCompanion.insert(
              orderId: orderId,
              lineNo: l.lineNo,
              productId: l.productId,
              quantity: l.quantity,
              unitPrice: l.unitPrice,
              lineNet: l.net,
              lineTax: l.tax,
              nameJson: Value(jsonEncode(cart[i].name)),
              displayUnitPrice:
                  Value(s.pricesIncludeVat ? r.priceWithVat : r.price),
            ));
      }
    });
    return (await getOrder(orderId))!;
  }

  Future<WahaOrder?> getOrder(String orderId) async {
    final o = await (db.select(db.localOrders)..where((t) => t.orderId.equals(orderId)))
        .getSingleOrNull();
    if (o == null) return null;
    final items = await (db.select(db.localOrderItems)
          ..where((t) => t.orderId.equals(orderId))
          ..orderBy([(t) => OrderingTerm.asc(t.lineNo)]))
        .get();
    final pays = await (db.select(db.localPayments)
          ..where((t) => t.orderId.equals(orderId)))
        .get();
    var paid = Dec.fromInt(0).roundHalfUp(2);
    for (final p in pays) {
      paid = paid + Dec.parse(p.amount);
    }
    return WahaOrder(
      orderId: o.orderId,
      status: o.status,
      subtotal: double.parse(o.subtotalAmount),
      tax: double.parse(o.taxAmount),
      total: double.parse(o.totalAmount),
      taxRate: double.tryParse(o.taxRate),
      currency: o.currency,
      username: o.username,
      displayId: o.displayId,
      storeId: o.storeId,
      createdAt: o.createdAt,
      orderReference: o.orderReference,
      paymentMethod: pays.isEmpty ? null : pays.last.provider,
      amountPaid: double.parse(paid.toFixed(2)),
      discountAmount: double.tryParse(o.discountAmount ?? '') ?? 0,
      items: [
        for (final i in items)
          QuoteLine(
            productId: i.productId,
            name: (jsonDecode(i.nameJson ?? '{}') as Map).cast<String, dynamic>(),
            quantity: double.parse(i.quantity),
            unitPrice: double.parse(i.displayUnitPrice ?? i.unitPrice),
            lineTotal: double.parse(
                (Dec.parse(i.lineNet) + Dec.parse(i.lineTax)).toFixed(2)),
          ),
      ],
    );
  }

  /// Takes a cash part. [amount] null = everything still unpaid. The change is
  /// worked out on the cash part only; the last part marks the sale PAID and
  /// queues it for sending.
  Future<PayResult> payCash(String orderId,
      {double? tendered, double? amount}) async {
    final o = await (db.select(db.localOrders)..where((t) => t.orderId.equals(orderId)))
        .getSingleOrNull();
    if (o == null) throw OrderNotFoundException(404, 'Order not found');
    if (o.status != 'CREATED') {
      throw OrderAlreadyPaidException(409, 'Order is already ${o.status}');
    }
    final before = (await getOrder(orderId))!;
    final total = Dec.parse(o.totalAmount);
    final left = Dec.parse(
        (double.parse(o.totalAmount) - before.amountPaid).toStringAsFixed(2));
    final part = amount == null ? left : Dec.parse(amount.toStringAsFixed(2));
    if (part.unscaled == BigInt.zero || _gt(part, left)) {
      throw UnknownApiException(
          400, 'The amount is more than what is left to pay');
    }
    final given = tendered == null ? part : Dec.parse(tendered.toStringAsFixed(2));
    if (_gt(part, given)) {
      throw UnknownApiException(400, 'The cash received is less than the amount');
    }
    final change = (double.parse(given.toFixed(2)) - double.parse(part.toFixed(2)))
        .toStringAsFixed(2);
    final now = DateTime.now().toUtc().toIso8601String();
    final completes = !_gt(left, part); // part == left
    await db.transaction(() async {
      await db.into(db.localPayments).insert(LocalPaymentsCompanion.insert(
            paymentId: _uuid.v7(),
            orderId: orderId,
            provider: 'cash',
            outcome: 'PAID',
            amount: part.toFixed(2),
            tendered: Value(given.toFixed(2)),
            changeDue: Value(change),
            createdAt: now,
          ));
      if (completes) {
        await (db.update(db.localOrders)..where((t) => t.orderId.equals(orderId)))
            .write(LocalOrdersCompanion(
                status: const Value('PAID'),
                paidAt: Value(now),
                syncState: const Value('PENDING')));
      }
    });
    final after = (await getOrder(orderId))!;
    total; // (kept for clarity: the total never changes after creation)
    return PayResult(
      paid: completes,
      status: completes ? 'PAID' : 'PARTIAL',
      order: after,
      changeDue: double.parse(change),
      amountPaid: after.amountPaid,
      remaining: double.parse((double.parse(o.totalAmount) - after.amountPaid)
          .toStringAsFixed(2)),
    );
  }

  bool _gt(Dec a, Dec b) =>
      (a.toFixed(2) == b.toFixed(2)) ? false : double.parse(a.toFixed(2)) > double.parse(b.toFixed(2));

  /// An unpaid sale with no payment taken, as the server needs it to create
  /// the same sale under the same id (before a card or link payment). Null
  /// when part of it was already paid here.
  Future<LocalSaleForServer?> forServer(String orderId) async {
    final o = await (db.select(db.localOrders)..where((t) => t.orderId.equals(orderId)))
        .getSingleOrNull();
    if (o == null) throw OrderNotFoundException(404, 'Order not found');
    final pays = await (db.select(db.localPayments)
          ..where((t) => t.orderId.equals(orderId)))
        .get();
    if (pays.isNotEmpty || o.status != 'CREATED') return null;
    final items = await (db.select(db.localOrderItems)
          ..where((t) => t.orderId.equals(orderId))
          ..orderBy([(t) => OrderingTerm.asc(t.lineNo)]))
        .get();
    return LocalSaleForServer(
      storeId: o.storeId,
      username: o.username,
      discountPercent: double.tryParse(o.discountPercent ?? ''),
      items: [
        for (final i in items)
          CartItem(
            productId: i.productId,
            name: (jsonDecode(i.nameJson ?? '{}') as Map).cast<String, dynamic>(),
            quantity: double.parse(i.quantity),
          ),
      ],
    );
  }

  /// Cancels a sale that has no payment yet. A sale with a payment stays.
  Future<void> cancel(String orderId) async {
    final o = await (db.select(db.localOrders)..where((t) => t.orderId.equals(orderId)))
        .getSingleOrNull();
    if (o == null) throw OrderNotFoundException(404, 'Order not found');
    final pays = await (db.select(db.localPayments)
          ..where((t) => t.orderId.equals(orderId)))
        .get();
    if (o.status != 'CREATED' || pays.isNotEmpty) {
      throw OrderAlreadyPaidException(409, 'Order cannot be cancelled');
    }
    await db.transaction(() async {
      await (db.delete(db.localOrderItems)..where((t) => t.orderId.equals(orderId))).go();
      await (db.delete(db.localOrders)..where((t) => t.orderId.equals(orderId))).go();
    });
  }
}

class LocalSaleForServer {
  final int storeId;
  final String? username;
  final double? discountPercent;
  final List<CartItem> items;
  LocalSaleForServer(
      {required this.storeId,
      required this.username,
      required this.discountPercent,
      required this.items});
}
