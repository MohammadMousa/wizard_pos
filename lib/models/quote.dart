
/// An offer the server applied: its id and display name (and the Arabic
/// name, when the shop gave one).
class AppliedOffer {
  final int id;
  final String name;
  final String? nameAr;

  const AppliedOffer({required this.id, required this.name, this.nameAr});

  static AppliedOffer? fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    if (id is! num) return null;
    final ar = json['nameAr'];
    return AppliedOffer(
        id: id.toInt(),
        name: (json['name'] ?? '').toString(),
        nameAr: ar is String && ar.trim().isNotEmpty ? ar : null);
  }
}

/// The coupon the server applied: its code, name and its own share of the
/// discount (already included in the order's total discount).
class AppliedCoupon {
  final String code;
  final String name;
  final double discountAmount;

  const AppliedCoupon(
      {required this.code, required this.name, required this.discountAmount});

  static AppliedCoupon? fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) return null;
    final code = json['code'];
    if (code == null) return null;
    return AppliedCoupon(
      code: code.toString(),
      name: (json['name'] ?? '').toString(),
      discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// The cashier's discount on the whole sale. [amount] is already inside the
/// total discount and the line discounts.
class ManualDiscount {
  final double percent;
  final double amount;

  const ManualDiscount({required this.percent, required this.amount});

  static ManualDiscount? fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) return null;
    final percent = json['percent'];
    if (percent is! num || percent <= 0) return null;
    return ManualDiscount(
      percent: percent.toDouble(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class QuoteLine {
  final int productId;
  final Map<String, dynamic> name; // {"ar": "...", "en": "..."}
  final double quantity;
  final double unitPrice;
  final double lineTotal;

  /// Server-calculated discount on this line (own offer plus its share of
  /// the invoice offer). Zero when the backend sends no offer fields.
  final double discountAmount;
  final AppliedOffer? offer;

  const QuoteLine({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    this.discountAmount = 0.0,
    this.offer,
  });

  factory QuoteLine.fromJson(Map<String, dynamic> json) => QuoteLine(
        productId: json['productId'] as int,
        name: (json['name'] as Map<String, dynamic>?) ?? {},
        quantity: (json['quantity'] as num).toDouble(),
        unitPrice: (json['unitPrice'] as num).toDouble(),
        lineTotal: (json['lineTotal'] as num).toDouble(),
        discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0.0,
        offer: AppliedOffer.fromJson(json['offer']),
      );
}

class Quote {
  final double subtotal;
  final double tax;
  final double total;
  final List<QuoteLine> items;

  /// Total discount from all offers, and the invoice-level offer if any.
  final double discountAmount;
  final AppliedOffer? invoiceOffer;
  final AppliedCoupon? coupon;
  final ManualDiscount? manualDiscount;

  const Quote({
    required this.subtotal,
    required this.tax,
    required this.total,
    required this.items,
    this.discountAmount = 0.0,
    this.invoiceOffer,
    this.coupon,
    this.manualDiscount,
  });

  factory Quote.fromJson(Map<String, dynamic> json) => Quote(
        subtotal: (json['subtotal'] as num).toDouble(),
        tax: (json['tax'] as num).toDouble(),
        total: (json['total'] as num).toDouble(),
        items: (json['items'] as List<dynamic>)
            .map((e) => QuoteLine.fromJson(e as Map<String, dynamic>))
            .toList(),
        discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0.0,
        invoiceOffer: AppliedOffer.fromJson(json['invoiceOffer']),
        coupon: AppliedCoupon.fromJson(json['coupon']),
        manualDiscount: ManualDiscount.fromJson(json['manualDiscount']),
      );
}
