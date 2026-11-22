import '../utils/quantity.dart';

class CartItem {
  final int productId;
  // Bilingual, like Product.name ({"ar": "...", "en": "..."}) — resolved
  // live at render time via localeName(), not baked into a flat string at
  // add-to-cart time. Baking it in meant switching the app language later
  // couldn't re-resolve a name that was never kept.
  final Map<String, dynamic> name;
  final int? imageResourceId;

  /// Whole pieces, or kilograms (up to 3 decimals) when [soldByWeight].
  double quantity;

  /// Weighed goods: the quantity is a weight the cashier enters, not a count.
  final bool soldByWeight;

  CartItem({
    required this.productId,
    required this.name,
    required num quantity,
    this.imageResourceId,
    this.soldByWeight = false,
  }) : quantity = quantity.toDouble();

  /// For holding a cart on the device (names and images only, no money).
  Map<String, dynamic> toJson() => {
        'productId': productId,
        'name': name,
        'imageResourceId': imageResourceId,
        'quantity': quantity,
        'soldByWeight': soldByWeight,
      };

  factory CartItem.fromJson(Map<String, dynamic> j) => CartItem(
        productId: j['productId'] as int,
        name: (j['name'] as Map?)?.cast<String, dynamic>() ?? {},
        imageResourceId: j['imageResourceId'] as int?,
        quantity: (j['quantity'] as num?) ?? 1,
        soldByWeight: j['soldByWeight'] as bool? ?? false,
      );

  Map<String, dynamic> toOrderLine() => {
        'productId': productId,
        'quantity': orderQuantity(quantity),
      };
}
