/// Quantities are whole pieces, or up to three decimals for goods sold by
/// weight (0.750 kg). The backend refuses more than three decimals.

/// 0.7500001 -> 0.75; 2.0 -> 2.0. Rounds to three decimals.
double roundQuantity(double q) => (q * 1000).round() / 1000;

/// 2 -> "2", 0.75 -> "0.75", 1.5 -> "1.5": no trailing zeros, no ".0".
String formatQuantity(double q) {
  final r = roundQuantity(q);
  if (r == r.roundToDouble()) return r.toInt().toString();
  var s = r.toStringAsFixed(3);
  while (s.endsWith('0')) {
    s = s.substring(0, s.length - 1);
  }
  return s;
}

/// What goes in an order line: a whole number when it is one (so pieces look
/// like pieces to the server), otherwise the rounded decimal.
num orderQuantity(double q) {
  final r = roundQuantity(q);
  return r == r.roundToDouble() ? r.toInt() : r;
}

/// A typed weight/quantity: comma or dot, up to three decimals, above zero and
/// at most 9999.999. Null when it is not acceptable.
double? parseWeight(String text) {
  final v = double.tryParse(text.trim().replaceAll(',', '.'));
  if (v == null || v.isNaN || v.isInfinite) return null;
  final r = roundQuantity(v);
  if (r < 0.001 || r > 9999.999) return null;
  return r;
}
