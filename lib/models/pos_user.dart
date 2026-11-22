/// A customer a cashier can attach to a sale: an ordinary user of the
/// company (name and phone come from the user's profile and may be empty).
class PosUser {
  final String username;
  final String? name;
  final String? phone;
  final String? email;

  const PosUser(
      {required this.username, this.name, this.phone, this.email});

  factory PosUser.fromJson(Map<String, dynamic> j) => PosUser(
        username: j['username'] as String,
        name: j['name'] as String?,
        phone: j['phone'] as String?,
        email: j['email'] as String?,
      );

  Map<String, dynamic> toJson() =>
      {'username': username, 'name': name, 'phone': phone, 'email': email};

  /// What the cashier reads: the name when there is one, else the username.
  String get label => (name != null && name!.trim().isNotEmpty) ? name! : username;
}

/// A customer's sales history (paid orders only).
class PosUserSummary {
  final int orderCount;
  final double totalSpent;
  final String? lastOrderAt;
  final List<PosUserOrder> lastOrders;

  const PosUserSummary(
      {required this.orderCount,
      required this.totalSpent,
      this.lastOrderAt,
      this.lastOrders = const []});

  factory PosUserSummary.fromJson(Map<String, dynamic> j) => PosUserSummary(
        orderCount: (j['orderCount'] as num?)?.toInt() ?? 0,
        totalSpent: (j['totalSpent'] as num?)?.toDouble() ?? 0,
        lastOrderAt: j['lastOrderAt'] as String?,
        lastOrders: ((j['lastOrders'] as List<dynamic>?) ?? [])
            .map((e) => PosUserOrder.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class PosUserOrder {
  final String number;
  final String date;
  final double total;

  const PosUserOrder(
      {required this.number, required this.date, required this.total});

  factory PosUserOrder.fromJson(Map<String, dynamic> j) => PosUserOrder(
        number: (j['number'] ?? '').toString(),
        date: (j['date'] ?? '').toString(),
        total: (j['total'] as num?)?.toDouble() ?? 0,
      );
}
