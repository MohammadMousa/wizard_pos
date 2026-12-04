/// Saudi Riyal sign (Unicode 17). Drawn from the bundled 'Saudi Riyal'
/// font, which the theme lists first as a fallback.
const String riyalSign = '\u20C1';

// Left-to-right isolate: keeps the minus, the amount and the symbol together
// and in this order inside Arabic text.
const String _lri = '\u2066';
const String _pdi = '\u2069';

/// The symbol for a currency code: the riyal sign for SAR, otherwise the
/// usual sign or the code itself.
String currencySymbol(String? currency) {
  if (currency == null) return '';
  switch (currency.toUpperCase()) {
    case 'SAR':
      return riyalSign;
    case 'USD':
      return '\$';
    case 'EUR':
      return '€';
    default:
      return currency;
  }
}

/// One money format for the whole app: amount with two decimals and the
/// currency symbol, as one left-to-right unit. Pass a discount as a negative
/// number (not with a "-" in front) so the minus stays inside the unit.
String formatMoney(double amount, String? currency) {
  // No "-0.00": a zero (or a minus that rounds away) is plain 0.00.
  if (amount.abs() < 0.005) amount = 0;
  final s = amount.toStringAsFixed(2);
  if (currency == null || currency.isEmpty) return '$_lri$s$_pdi';
  final u = currency.toUpperCase();
  final String text;
  if (u == 'USD' || u == 'EUR') {
    text = amount < 0
        ? '-${currencySymbol(u)}${(-amount).toStringAsFixed(2)}'
        : '${currencySymbol(u)}$s';
  } else {
    text = '$s\u00A0${currencySymbol(u)}';
  }
  return '$_lri$text$_pdi';
}

/// [formatMoney] for an amount stored as text.
String formatMoneyText(String amount, String? currency) {
  final v = double.tryParse(amount);
  if (v != null) return formatMoney(v, currency);
  return '$_lri$amount ${currencySymbol(currency)}$_pdi';
}
