import 'order.dart';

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

/// The part of a return (or sale) that went on a customer's account.
class CreditedToAccount {
  final int customerId;
  final String name;
  final double amount;
  const CreditedToAccount(
      {required this.customerId, required this.name, required this.amount});

  static CreditedToAccount? fromJson(Object? j) {
    if (j is! Map<String, dynamic>) return null;
    return CreditedToAccount(
        customerId: (j['customerId'] as num?)?.toInt() ?? 0,
        name: (j['name'] as String?) ?? '',
        amount: (j['amount'] as num?)?.toDouble() ?? 0);
  }
}

/// An order and what can still be returned from it.
class ReturnableOrder {
  final String orderId;
  final String status;
  final String? invoiceNumber;
  final bool paidInCash;
  final List<ReturnLine> lines;

  /// Set when the sale (or part of it) was on a customer's account.
  final CreditedToAccount? onAccount;

  const ReturnableOrder({
    required this.orderId,
    required this.status,
    this.invoiceNumber,
    required this.paidInCash,
    required this.lines,
    this.onAccount,
  });

  bool get isPaid => status == 'PAID';
  bool get hasReturnable => lines.any((l) => l.returnableQuantity > 0);

  factory ReturnableOrder.fromJson(Map<String, dynamic> j) => ReturnableOrder(
        orderId: j['orderId'] as String,
        status: j['status'] as String,
        invoiceNumber: j['invoiceNumber'] as String?,
        paidInCash: j['paidInCash'] == true,
        onAccount: CreditedToAccount.fromJson(j['creditedToAccount']),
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

  /// The part taken off a customer's account instead of being refunded.
  final CreditedToAccount? credited;

  const ReturnResult({
    this.credited,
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
        credited: CreditedToAccount.fromJson(j['creditedToAccount']),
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

/// A product exchange: the return, the new sale it pays, and what is left.
class ExchangeResult {
  final ReturnResult returned;
  final WahaOrder newOrder;
  final double creditApplied;
  final double amountDue; // the customer still pays this on the new sale
  final double refundDue; // the till gives back this

  const ExchangeResult(
      {required this.returned,
      required this.newOrder,
      required this.creditApplied,
      required this.amountDue,
      required this.refundDue});

  factory ExchangeResult.fromJson(Map<String, dynamic> j) => ExchangeResult(
        returned: ReturnResult.fromJson(j['return'] as Map<String, dynamic>),
        newOrder: WahaOrder.fromJson(j['newOrder'] as Map<String, dynamic>),
        creditApplied: (j['creditApplied'] as num?)?.toDouble() ?? 0,
        amountDue: (j['amountDue'] as num?)?.toDouble() ?? 0,
        refundDue: (j['refundDue'] as num?)?.toDouble() ?? 0,
      );
}
