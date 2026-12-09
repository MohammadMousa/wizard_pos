import 'product_unit.dart';

class Product {
  final int id;
  final String barcode;
  final Map<String, dynamic> name; // {"ar": "...", "en": "..."}
  final Map<String, dynamic>? description;
  final double price;
  final bool active;
  final int? scopeStoreId;
  final bool publicListed;
  final int? categoryId;
  final int? imageResourceId;
  /// Gallery images (additional product photos beyond the avatar).
  /// Populated from GET /api/products/{id} — empty on list responses.
  final List<int> imageResourceIds;
  /// Free-form tags. Populated from GET /api/products/{id} — empty on list responses.
  final List<String> tags;

  /// True when the quantity can have decimals (kg); false = whole pieces only.
  final bool soldByWeight;

  /// Larger units the product can be sold in (from the product detail and
  /// the barcode lookup; empty on list responses).
  final List<ProductUnit> units;

  /// The unit whose barcode was scanned; null for the product's own barcode.
  final ProductUnit? scannedUnit;

  const Product({
    this.units = const [],
    this.scannedUnit,
    required this.id,
    required this.barcode,
    required this.name,
    this.description,
    required this.price,
    required this.active,
    this.scopeStoreId,
    this.publicListed = true,
    this.categoryId,
    this.imageResourceId,
    this.imageResourceIds = const [],
    this.tags = const [],
    this.soldByWeight = false,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] as int,
        soldByWeight: json['soldByWeight'] == true,
        barcode: json['barcode'] as String,
        name: (json['name'] as Map<String, dynamic>?) ?? {},
        description: json['description'] as Map<String, dynamic>?,
        price: (json['price'] as num).toDouble(),
        active: json['active'] as bool? ?? true,
        scopeStoreId: json['scopeStoreId'] as int?,
        publicListed: json['publicListed'] as bool? ?? true,
        categoryId: json['categoryId'] as int?,
        imageResourceId: json['imageResourceId'] as int?,
        imageResourceIds: (json['imageResourceIds'] as List<dynamic>?)
                ?.map((e) => (e as num).toInt())
                .toList() ??
            const [],
        tags: (json['tags'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
        units: (json['units'] as List<dynamic>?)
                ?.whereType<Map<String, dynamic>>()
                .where((u) => u['active'] != false)
                .map(ProductUnit.fromJson)
                .toList() ??
            const [],
        scannedUnit: json['scannedUnit'] is Map<String, dynamic>
            ? ProductUnit.fromJson(json['scannedUnit'] as Map<String, dynamic>)
            : null,
      );

  Product copyWith({
    Map<String, dynamic>? name,
    Map<String, dynamic>? description,
    double? price,
    bool? active,
    bool? publicListed,
    int? categoryId,
    int? imageResourceId,
    bool clearAvatar = false,
    List<int>? imageResourceIds,
    List<String>? tags,
  }) =>
      Product(
        id: id,
        barcode: barcode,
        name: name ?? this.name,
        description: description ?? this.description,
        price: price ?? this.price,
        active: active ?? this.active,
        scopeStoreId: scopeStoreId,
        publicListed: publicListed ?? this.publicListed,
        categoryId: categoryId ?? this.categoryId,
        imageResourceId: clearAvatar ? null : (imageResourceId ?? this.imageResourceId),
        imageResourceIds: imageResourceIds ?? this.imageResourceIds,
        tags: tags ?? this.tags,
        units: units,
        scannedUnit: scannedUnit,
      );
}
