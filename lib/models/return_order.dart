/// One line of an order, as the returns screen needs it
/// (GET /api/orders/{id}/returns).
class ReturnLine {
  final int productId;
  final String? barcode;
  final Map<String, dynamic> name; // {"en": "...", "ar": "..."}
  final bool soldByWeight;
  final double quantity;
  final double returnedQuantity;
  final double returnableQuantity;

  /// What was really paid for the whole line (after offers), without / with tax.
  final double netPaid;
  final double taxPaid;

  const ReturnLine({
    required this.productId,
    this.barcode,
    required this.name,
    required this.soldByWeight,
    required this.quantity,
    required this.returnedQuantity,
    required this.returnableQuantity,
    required this.netPaid,
    required this.taxPaid,
  });

  /// About what returning [qty] of this line gives back. The server works out
  /// the exact figure (the last piece takes what is left); this is for the
  /// cashier's preview only.
  double estimate(double qty) =>
      quantity == 0 ? 0 : (netPaid + taxPaid) * qty / quantity;

  factory ReturnLine.fromJson(Map<String, dynamic> j) {
    double d(String k) => (j[k] as num?)?.toDouble() ?? 0.0;
    return ReturnLine(
      productId: (j['productId'] as num).toInt(),
      barcode: j['barcode'] as String?,
      name: {'en': j['nameEn'], 'ar': j['nameAr']},
      soldByWeight: j['soldByWeight'] == true,
      quantity: d('quantity'),
      returnedQuantity: d('returnedQuantity'),
      returnableQuantity: d('returnableQuantity'),
      netPaid: d('netPaid'),
      taxPaid: d('taxPaid'),
    );
  }
}

/// An order and what can still be returned from it.
class ReturnableOrder {
  final String orderId;
  final String status;
  final String? invoiceNumber;
  final bool paidInCash;
  final List<ReturnLine> lines;

  const ReturnableOrder({
    required this.orderId,
    required this.status,
    this.invoiceNumber,
    required this.paidInCash,
    required this.lines,
  });

  bool get isPaid => status == 'PAID';
  bool get hasReturnable => lines.any((l) => l.returnableQuantity > 0);

  factory ReturnableOrder.fromJson(Map<String, dynamic> j) => ReturnableOrder(
        orderId: j['orderId'] as String,
        status: j['status'] as String,
        invoiceNumber: j['invoiceNumber'] as String?,
        paidInCash: j['paidInCash'] == true,
        lines: ((j['lines'] as List?) ?? const [])
            .map((e) => ReturnLine.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// A return the server recorded (POST /api/orders/{id}/returns).
class ReturnResult {
  final String creditNoteNumber;
  final double total;
  final String? currency;
  final String refundMethod; // CASH | ORIGINAL_METHOD
  final String refundStatus; // REFUNDED | PENDING_PROVIDER
  final String? creditNoteUrl;
  final bool alreadySaved;

  const ReturnResult({
    required this.creditNoteNumber,
    required this.total,
    this.currency,
    required this.refundMethod,
    required this.refundStatus,
    this.creditNoteUrl,
    this.alreadySaved = false,
  });

  bool get isCash => refundMethod == 'CASH';
  bool get isPending => refundStatus == 'PENDING_PROVIDER';

  factory ReturnResult.fromJson(Map<String, dynamic> j) => ReturnResult(
        creditNoteNumber: j['creditNoteNumber'] as String,
        total: (j['total'] as num).toDouble(),
        currency: j['currency'] as String?,
        refundMethod: j['refundMethod'] as String,
        refundStatus: j['refundStatus'] as String,
        creditNoteUrl: j['creditNoteUrl'] as String?,
        alreadySaved: j['alreadySaved'] == true,
      );
}

/// An order found by invoice number (GET /api/pos/orders/lookup).
class InvoiceHit {
  final String orderId;
  final String invoiceNumber;
  final double total;
  final String? currency;
  final double refunded;
  final String? issuedAt;
  final bool returnable;

  const InvoiceHit({
    required this.orderId,
    required this.invoiceNumber,
    required this.total,
    this.currency,
    required this.refunded,
    this.issuedAt,
    this.returnable = true,
  });

  factory InvoiceHit.fromJson(Map<String, dynamic> j) => InvoiceHit(
        orderId: j['orderId'] as String,
        invoiceNumber: (j['invoiceNumber'] as String?) ?? '',
        total: (j['total'] as num?)?.toDouble() ?? 0,
        currency: j['currency'] as String?,
        refunded: (j['refunded'] as num?)?.toDouble() ?? 0,
        issuedAt: (j['issuedAt'] ?? j['createdAt']) as String?,
        returnable: j['returnable'] as bool? ?? true,
      );
}
