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

  /// The cashier discount without VAT ("0.00" when there is none).
  final String discount;
  const PricedCart(this.lines, this.subtotal, this.tax, this.total,
      {this.discount = '0.00'});
}

/// a / b rounded half-up to a whole number (neither negative, b above zero).
BigInt _divHalfUp(BigInt a, BigInt b) => (a * BigInt.two + b) ~/ (b * BigInt.two);

/// Local pricing, as the server expects it: gross = unit price x quantity per
/// line; a cashier discount of [discountPercent] on the whole sale is worked
/// out on the sum of the grosses and shared over the lines in proportion (the
/// leftover cents go to the largest line, the first on a tie); net = gross -
/// share; tax per line = net x VAT rate; subtotal = sum of nets, total =
/// subtotal + tax. All money is rounded half-up to 2 places. No offers or
/// coupons offline.
PricedCart priceCart(List<PricingInput> items,
    {required String vatRate, String? discountPercent}) {
  if (items.isEmpty) throw ArgumentError('Cannot price an empty cart');
  final rate = Dec.parse(vatRate);
  final gross = <BigInt>[];
  for (final it in items) {
    final qty = Dec.parse(it.quantity);
    if (qty.unscaled == BigInt.zero) {
      throw ArgumentError('Quantity must be above zero');
    }
    gross.add((Dec.parse(it.unitPrice) * qty).cents);
  }
  final sumGross = gross.fold(BigInt.zero, (a, b) => a + b);

  // The percent in hundredths: 7.5 % is 750 of 10000.
  final percent =
      discountPercent == null ? BigInt.zero : Dec.parse(discountPercent).cents;
  final discount = _divHalfUp(sumGross * percent, BigInt.from(10000));
  final share = [
    for (final g in gross)
      sumGross == BigInt.zero ? BigInt.zero : _divHalfUp(discount * g, sumGross)
  ];
  var largest = 0;
  for (var i = 1; i < gross.length; i++) {
    if (gross[i] > gross[largest]) largest = i;
  }
  share[largest] += discount - share.fold(BigInt.zero, (a, b) => a + b);

  var subtotal = BigInt.zero;
  var tax = BigInt.zero;
  final lines = <PricedLine>[];
  for (var i = 0; i < items.length; i++) {
    final it = items[i];
    final net = gross[i] - share[i];
    final lineTax = (Dec.fromCents(net) * rate).cents;
    subtotal += net;
    tax += lineTax;
    lines.add(PricedLine(i + 1, it.productId, it.quantity, it.unitPrice,
        Dec.fromCents(net).toFixed(2), Dec.fromCents(lineTax).toFixed(2)));
  }
  String money(BigInt cents) => Dec.fromCents(cents).toFixed(2);
  return PricedCart(
      lines, money(subtotal), money(tax), money(subtotal + tax),
      discount: money(discount));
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
