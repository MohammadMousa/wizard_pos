import '../utils/quantity.dart';
import 'product_unit.dart';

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

  /// The unit this line is counted in (null = the base unit, the piece or
  /// kilo). When set, [quantity] counts that unit: 2 cartons.
  ProductUnit? unit;

  /// Other units the product can be sold in, for the cashier to switch to.
  List<ProductUnit> units;

  /// How many base pieces the line holds (what stock and returns count).
  double get baseQuantity => quantity * (unit?.factor ?? 1);

  CartItem({
    required this.productId,
    required this.name,
    required num quantity,
    this.imageResourceId,
    this.soldByWeight = false,
    this.unit,
    this.units = const [],
  }) : quantity = quantity.toDouble();

  /// For holding a cart on the device (names and images only, no money).
  Map<String, dynamic> toJson() => {
        'productId': productId,
        'name': name,
        'imageResourceId': imageResourceId,
        'quantity': quantity,
        'soldByWeight': soldByWeight,
        if (unit != null) 'unit': unit!.toJson(),
        if (units.isNotEmpty) 'units': [for (final u in units) u.toJson()],
      };

  CartItem copy() => CartItem(
      productId: productId,
      name: name,
      quantity: quantity,
      imageResourceId: imageResourceId,
      soldByWeight: soldByWeight,
      unit: unit,
      units: units);

  /// Adds [qty] of [addUnit] (null = base). The same unit adds up; a
  /// different unit collapses the line to base pieces, because the server
  /// takes a product on one line only.
  void addQuantity(double qty, ProductUnit? addUnit) {
    if (addUnit?.id == unit?.id) {
      quantity = roundQuantity(quantity + qty);
    } else {
      quantity = roundQuantity(baseQuantity + qty * (addUnit?.factor ?? 1));
      unit = null;
    }
  }

  /// Counts the line in [newUnit] (null = base). Keeps the amount when the
  /// switch comes out in whole units, otherwise starts again from 1.
  void switchUnit(ProductUnit? newUnit) {
    final base = baseQuantity;
    final q = base / (newUnit?.factor ?? 1);
    unit = newUnit;
    quantity = (q - q.roundToDouble()).abs() < 1e-9 && q >= 1 ? q.roundToDouble() : 1;
  }

  factory CartItem.fromJson(Map<String, dynamic> j) => CartItem(
        productId: j['productId'] as int,
        name: (j['name'] as Map?)?.cast<String, dynamic>() ?? {},
        imageResourceId: j['imageResourceId'] as int?,
        quantity: (j['quantity'] as num?) ?? 1,
        soldByWeight: j['soldByWeight'] as bool? ?? false,
        unit: j['unit'] is Map
            ? ProductUnit.fromJson((j['unit'] as Map).cast<String, dynamic>())
            : null,
        units: [
          for (final u in (j['units'] as List?) ?? const [])
            ProductUnit.fromJson((u as Map).cast<String, dynamic>())
        ],
      );

  Map<String, dynamic> toOrderLine() => {
        'productId': productId,
        'quantity': orderQuantity(quantity),
        if (unit != null) 'unitId': unit!.id,
      };
}
