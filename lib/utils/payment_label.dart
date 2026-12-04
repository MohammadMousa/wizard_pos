import '../l10n/generated/app_localizations.dart';

/// A payment provider key from the server ("cash", "terminal", "simulated",
/// "stripe"…) as a label. Same names as the admin portal.
String paymentProviderLabel(String key, AppLocalizations l10n) {
  final k = key.trim().toLowerCase();
  return switch (k) {
    'cash' => l10n.ordersCash,
    'card' || 'terminal' => l10n.ordersCard,
    'simulated' => l10n.ordersOnlineCard,
    'stripe' => 'Stripe',
    'myfatoorah' => 'MyFatoorah',
    _ => k
        .split(RegExp(r'[_\s-]+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' '),
  };
}

/// Several providers of one split sale, each named once: "Cash + Card".
String paymentProvidersLabel(List<String> keys, AppLocalizations l10n) =>
    keys.map((k) => paymentProviderLabel(k, l10n)).toSet().join(' + ');
