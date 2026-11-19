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

  Map<String, dynamic> toOrderLine() => {
        'productId': productId,
        'quantity': orderQuantity(quantity),
      };
}
