/// Rounds a money amount to two decimals (display and comparison only — the
/// server decides the real change).
double roundMoney(double v) => (v * 100).round() / 100;

/// The change for [tendered] against [total], or null when the cash handed
/// over is less than the total.
double? changeFor(double tendered, double total) {
  final c = roundMoney(tendered - total);
  return c < 0 ? null : c;
}

/// One-tap "customer handed me this" amounts: the exact total, then the
/// next whole notes above it (5, 10, 50, 100, 500, 1000), without repeats.
List<double> cashQuickAmounts(double total) {
  final out = <double>[roundMoney(total)];
  for (final step in const [5, 10, 50, 100, 500, 1000]) {
    final up = (total / step).ceil() * step.toDouble();
    if (up > total && !out.contains(up)) out.add(up);
  }
  return out.take(5).toList();
}
