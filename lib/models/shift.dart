/// A cashier shift as the backend returns it (GET /api/pos/shifts/current and
/// the open / movement / close calls).
class ShiftMovement {
  final String type; // PAID_IN | PAID_OUT
  final double amount;
  final String reason;
  final String? by;
  final String? at;

  const ShiftMovement(
      {required this.type,
      required this.amount,
      required this.reason,
      this.by,
      this.at});

  bool get isIn => type == 'PAID_IN';

  factory ShiftMovement.fromJson(Map<String, dynamic> j) => ShiftMovement(
        type: j['type'] as String,
        amount: (j['amount'] as num).toDouble(),
        reason: (j['reason'] as String?) ?? '',
        by: j['by'] as String?,
        at: j['at'] as String?,
      );
}

class Shift {
  final int id;
  final String status; // OPEN | CLOSED
  final int cashierId;
  final String? cashierName;
  final String? terminalName;
  final double openingFloat;
  final String? openedAt;
  final String? closedAt;
  final double cashSales;
  final double cashRefunds;
  final double paidIn;
  final double paidOut;
  final double expectedCash;
  final double? countedCash; // set once closed
  final double? variance; // counted - expected, set once closed
  final List<ShiftMovement> movements;

  const Shift({
    required this.id,
    required this.status,
    required this.cashierId,
    this.cashierName,
    this.terminalName,
    required this.openingFloat,
    this.openedAt,
    this.closedAt,
    required this.cashSales,
    required this.cashRefunds,
    required this.paidIn,
    required this.paidOut,
    required this.expectedCash,
    this.countedCash,
    this.variance,
    this.movements = const [],
  });

  bool get isOpen => status == 'OPEN';

  factory Shift.fromJson(Map<String, dynamic> j) {
    double d(String k) => (j[k] as num?)?.toDouble() ?? 0.0;
    double? dn(String k) => (j[k] as num?)?.toDouble();
    return Shift(
      id: (j['id'] as num).toInt(),
      status: j['status'] as String,
      cashierId: (j['cashierId'] as num).toInt(),
      cashierName: j['cashierName'] as String?,
      terminalName: j['terminalName'] as String?,
      openingFloat: d('openingFloat'),
      openedAt: j['openedAt'] as String?,
      closedAt: j['closedAt'] as String?,
      cashSales: d('cashSales'),
      cashRefunds: d('cashRefunds'),
      paidIn: d('paidIn'),
      paidOut: d('paidOut'),
      expectedCash: d('expectedCash'),
      countedCash: dn('countedCash'),
      variance: dn('variance'),
      movements: ((j['movements'] as List?) ?? const [])
          .map((e) => ShiftMovement.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// What this terminal's drawer looks like right now.
class ShiftStatus {
  final bool open;
  final Shift? shift;

  /// True when the open shift belongs to the signed-in cashier.
  final bool mine;

  const ShiftStatus({required this.open, this.shift, this.mine = false});

  factory ShiftStatus.fromJson(Map<String, dynamic> j) => ShiftStatus(
        open: j['open'] == true,
        shift: j['shift'] is Map<String, dynamic>
            ? Shift.fromJson(j['shift'] as Map<String, dynamic>)
            : null,
        mine: j['mine'] == true,
      );
}
