/// One row of the till's "today's orders" list.
class TodayOrder {
  final String orderId;
  final int? displayId;
  final String? orderReference;
  final DateTime? createdAt;
  final String status;
  final double total;
  final String? currency;
  final List<String> paymentMethods;
  final String? cashierName;
  final String? customerName;
  final bool returned;
  final int? itemCount; // number of lines, when the server sends it

  const TodayOrder({
    required this.orderId,
    required this.status,
    required this.total,
    this.displayId,
    this.orderReference,
    this.createdAt,
    this.currency,
    this.paymentMethods = const [],
    this.cashierName,
    this.customerName,
    this.returned = false,
    this.itemCount,
  });

  factory TodayOrder.fromJson(Map<String, dynamic> j) => TodayOrder(
        orderId: j['orderId'] as String,
        displayId: (j['displayId'] as num?)?.toInt(),
        orderReference: j['orderReference'] as String?,
        createdAt: DateTime.tryParse('${j['createdAt']}')?.toLocal(),
        status: '${j['status']}',
        total: (j['total'] as num?)?.toDouble() ?? 0,
        currency: j['currency'] as String?,
        paymentMethods: [
          for (final m in (j['paymentMethods'] as List? ?? [])) '$m'
        ],
        cashierName: j['cashierName'] as String?,
        customerName:
            (j['customerName'] as String?) ?? (j['customer'] as String?),
        returned: j['returned'] == true,
        itemCount: (j['itemCount'] as num?)?.toInt(),
      );
}

class TodayOrdersPage {
  final List<TodayOrder> items;
  final int totalCount;
  const TodayOrdersPage(this.items, this.totalCount);
}
