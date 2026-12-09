import 'credit_customer.dart';
import 'order.dart';

class PayResult {
  final bool paid;
  final String status; // PAID | FAILED
  final String? detail; // e.g. "Simulated decline"
  final WahaOrder order;

  /// Cash only: the money to give back (0 when exact); null for other methods.
  final double? changeDue;

  /// Split payments: what is paid on the order so far and what is still due.
  final double? amountPaid;
  final double? remaining;

  /// The customer's account after a part went on account (null otherwise).
  final CreditCustomer? customer;

  /// A part was taken but the order is not complete yet.
  bool get partial => status == 'PARTIAL';

  const PayResult({
    required this.paid,
    required this.status,
    this.detail,
    required this.order,
    this.changeDue,
    this.amountPaid,
    this.remaining,
    this.customer,
  });

  factory PayResult.fromJson(Map<String, dynamic> json) => PayResult(
        paid: json['paid'] as bool,
        status: json['status'] as String,
        detail: json['detail'] as String?,
        order: WahaOrder.fromJson(json['order'] as Map<String, dynamic>),
        changeDue: (json['changeDue'] as num?)?.toDouble(),
        amountPaid: (json['amountPaid'] as num?)?.toDouble(),
        remaining: (json['remaining'] as num?)?.toDouble(),
        customer: json['customer'] is Map<String, dynamic>
            ? CreditCustomer.fromJson(json['customer'] as Map<String, dynamic>)
            : null,
      );
}
