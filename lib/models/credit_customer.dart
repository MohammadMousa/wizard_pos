/// A customer who may buy on account. [available] is what may still be put on
/// the account; null means the customer cannot buy on account at all.
class CreditCustomer {
  final int id;
  final String name;
  final String? nameAr;
  final String? phone;
  final double owed;
  final double? available;

  const CreditCustomer(
      {required this.id,
      required this.name,
      this.nameAr,
      this.phone,
      this.owed = 0,
      this.available});

  /// The Arabic name in an Arabic till when there is one, else the name.
  String displayNameIn(String lang) {
    final ar = nameAr?.trim() ?? '';
    return (lang == 'ar' && ar.isNotEmpty) ? ar : name;
  }

  bool get canBuyOnAccount => available != null && available! > 0;

  factory CreditCustomer.fromJson(Map<String, dynamic> j) => CreditCustomer(
        id: (j['id'] as num).toInt(),
        name: (j['name'] as String?) ?? '',
        nameAr: j['nameAr'] as String?,
        phone: j['phone'] as String?,
        owed: (j['owed'] as num?)?.toDouble() ?? 0,
        available: (j['available'] as num?)?.toDouble(),
      );
}
