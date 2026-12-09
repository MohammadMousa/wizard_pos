/// Counts for the stock badge (GET /api/admin/inventory/alerts).
class StockAlerts {
  final int lowStock;
  final int expired;
  final int expiringSoon;
  final int days;
  const StockAlerts(
      {this.lowStock = 0, this.expired = 0, this.expiringSoon = 0, this.days = 30});

  int get total => lowStock + expired + expiringSoon;

  factory StockAlerts.fromJson(Map<String, dynamic> j) => StockAlerts(
        lowStock: (j['lowStock'] as num?)?.toInt() ?? 0,
        expired: (j['expired'] as num?)?.toInt() ?? 0,
        expiringSoon: (j['expiringSoon'] as num?)?.toInt() ?? 0,
        days: (j['days'] as num?)?.toInt() ?? 30,
      );
}

/// One product at or under its minimum stock.
class LowStockItem {
  final String name;
  final double quantity;
  final double minStock;
  const LowStockItem(this.name, this.quantity, this.minStock);

  static LowStockItem from(Map<String, dynamic> j, String lang) {
    final ar = (j['nameAr'] as String?)?.trim() ?? '';
    final name = (lang == 'ar' && ar.isNotEmpty)
        ? ar
        : ((j['nameEn'] as String?) ?? ar);
    return LowStockItem(name, (j['quantity'] as num?)?.toDouble() ?? 0,
        (j['minStock'] as num?)?.toDouble() ?? 0);
  }
}

/// A batch that is expired or expiring soon.
class ExpiringBatch {
  final String name;
  final String? batchNo;
  final String? expiryDate;
  final double quantity;
  final int? daysLeft;
  final bool expired;
  const ExpiringBatch(this.name, this.batchNo, this.expiryDate, this.quantity,
      this.daysLeft, this.expired);

  static ExpiringBatch from(Map<String, dynamic> j, String lang) {
    final ar = (j['nameAr'] as String?)?.trim() ?? '';
    final name = (lang == 'ar' && ar.isNotEmpty)
        ? ar
        : ((j['nameEn'] as String?) ?? ar);
    return ExpiringBatch(
        name,
        j['batchNo'] as String?,
        j['expiryDate'] as String?,
        (j['quantity'] as num?)?.toDouble() ?? 0,
        (j['daysLeft'] as num?)?.toInt(),
        j['state'] == 'EXPIRED');
  }
}
