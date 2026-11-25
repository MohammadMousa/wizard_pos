import 'decimal.dart';

/// One cart line as priced locally. [unitPrice] is the price EXCLUDING VAT
/// from the saved product; [quantity] is plain decimal text (up to 3 places).
class PricingInput {
  final int productId;
  final String quantity;
  final String unitPrice;
  const PricingInput(this.productId, this.quantity, this.unitPrice);
}

class PricedLine {
  final int lineNo;
  final int productId;
  final String quantity;
  final String unitPrice;
  final String net; // 2 places
  final String tax; // 2 places
  const PricedLine(this.lineNo, this.productId, this.quantity, this.unitPrice,
      this.net, this.tax);
}

class PricedCart {
  final List<PricedLine> lines;
  final String subtotal;
  final String tax;
  final String total;
  const PricedCart(this.lines, this.subtotal, this.tax, this.total);
}

/// Local pricing, as the server expects it: net = unit price x quantity,
/// tax per line = net x VAT rate rounded half-up to 2 places, subtotal = sum
/// of line nets, tax = sum of line taxes, total = subtotal + tax. No offers
/// or coupons offline.
PricedCart priceCart(List<PricingInput> items, {required String vatRate}) {
  if (items.isEmpty) throw ArgumentError('Cannot price an empty cart');
  final rate = Dec.parse(vatRate);
  var subtotal = Dec.fromInt(0).roundHalfUp(2);
  var tax = Dec.fromInt(0).roundHalfUp(2);
  final lines = <PricedLine>[];
  for (var i = 0; i < items.length; i++) {
    final it = items[i];
    final qty = Dec.parse(it.quantity);
    if (qty.unscaled == BigInt.zero) throw ArgumentError('Quantity must be above zero');
    final net = (Dec.parse(it.unitPrice) * qty).roundHalfUp(2);
    final lineTax = (net * rate).roundHalfUp(2);
    subtotal = subtotal + net;
    tax = tax + lineTax;
    lines.add(PricedLine(i + 1, it.productId, it.quantity, it.unitPrice,
        net.toFixed(2), lineTax.toFixed(2)));
  }
  final total = subtotal + tax;
  return PricedCart(lines, subtotal.toFixed(2), tax.toFixed(2), total.toFixed(2));
}

/// Quantity as the exact text the server accepts: up to 3 decimals, no
/// trailing zeros ("2", "1.25").
String quantityText(double q) {
  var s = q.toStringAsFixed(3);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return s;
}
