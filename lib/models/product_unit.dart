/// A larger unit a product can be sold in (a box of 6, a carton of 12).
/// [factor] is how many base pieces one unit holds.
class ProductUnit {
  final int id;
  final String name;
  final String? nameAr;
  final double factor;

  const ProductUnit(
      {required this.id, required this.name, this.nameAr, required this.factor});

  factory ProductUnit.fromJson(Map<String, dynamic> j) => ProductUnit(
        id: (j['id'] as num).toInt(),
        name: (j['name'] as String?) ?? '',
        nameAr: j['nameAr'] as String?,
        factor: (j['factor'] as num?)?.toDouble() ?? 1,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'nameAr': nameAr, 'factor': factor};

  String displayNameIn(String lang) {
    final ar = nameAr?.trim() ?? '';
    return (lang == 'ar' && ar.isNotEmpty) ? ar : name;
  }
}
