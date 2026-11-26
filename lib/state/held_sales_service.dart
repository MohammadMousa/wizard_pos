import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/cart_item.dart';
import '../models/pos_user.dart';
import '../services/local_prefs.dart';

/// A cart put aside while the cashier serves someone else. Kept on this till
/// only; prices are worked out again when it is resumed.
class HeldSale {
  final String id;
  final DateTime heldAt;
  final String note;
  final List<CartItem> items;
  final String? coupon;
  final double? discountPercent;
  final PosUser? customer;

  /// What the cart came to when it was held, for the list only.
  final double total;
  final String? currency;

  HeldSale({
    required this.id,
    required this.heldAt,
    required this.note,
    required this.items,
    required this.coupon,
    required this.total,
    required this.currency,
    this.customer,
    this.discountPercent,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'heldAt': heldAt.toIso8601String(),
        'note': note,
        'items': [for (final i in items) i.toJson()],
        'coupon': coupon,
        'discountPercent': discountPercent,
        'customer': customer?.toJson(),
        'total': total,
        'currency': currency,
      };

  factory HeldSale.fromJson(Map<String, dynamic> j) => HeldSale(
        id: j['id'] as String,
        heldAt: DateTime.tryParse(j['heldAt'] as String? ?? '') ?? DateTime.now(),
        note: j['note'] as String? ?? '',
        items: [
          for (final i in (j['items'] as List? ?? []))
            CartItem.fromJson((i as Map).cast<String, dynamic>())
        ],
        coupon: j['coupon'] as String?,
        discountPercent: (j['discountPercent'] as num?)?.toDouble(),
        customer: j['customer'] == null
            ? null
            : PosUser.fromJson((j['customer'] as Map).cast<String, dynamic>()),
        total: (j['total'] as num?)?.toDouble() ?? 0,
        currency: j['currency'] as String?,
      );
}

class HeldSalesService extends ChangeNotifier {
  final List<HeldSale> _sales = [];
  int _seq = 0;

  List<HeldSale> get sales => List.unmodifiable(_sales);
  int get count => _sales.length;

  /// Reads the held carts saved on this device. Safe to call when storage is
  /// not available (tests): the list just stays empty.
  void load() {
    try {
      final raw = LocalPrefs.heldSales;
      if (raw == null || raw.isEmpty) return;
      _sales
        ..clear()
        ..addAll([
          for (final e in (jsonDecode(raw) as List))
            HeldSale.fromJson((e as Map).cast<String, dynamic>())
        ]);
      notifyListeners();
    } catch (_) {
      // A damaged list is not worth stopping the till for.
    }
  }

  void _save() {
    try {
      LocalPrefs.setHeldSales(jsonEncode([for (final s in _sales) s.toJson()]));
    } catch (_) {}
  }

  void hold({
    required List<CartItem> items,
    required String note,
    required String? coupon,
    required double total,
    required String? currency,
    PosUser? customer,
    double? discountPercent,
  }) {
    _sales.insert(
      0,
      HeldSale(
        id: '${DateTime.now().microsecondsSinceEpoch}-${_seq++}',
        heldAt: DateTime.now(),
        note: note.trim(),
        // Copies: the cart list is reused for the next customer.
        items: [
          for (final i in items)
            CartItem(
              productId: i.productId,
              name: i.name,
              quantity: i.quantity,
              imageResourceId: i.imageResourceId,
              soldByWeight: i.soldByWeight,
            )
        ],
        coupon: coupon,
        discountPercent: discountPercent,
        customer: customer,
        total: total,
        currency: currency,
      ),
    );
    _save();
    notifyListeners();
  }

  void remove(String id) {
    _sales.removeWhere((s) => s.id == id);
    _save();
    notifyListeners();
  }
}

final heldSalesService = HeldSalesService();
