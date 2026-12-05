/// Extracts a locale-aware display name from a bilingual JSON map
/// e.g. {"ar": "منتج", "en": "Product"}.
/// Falls back to 'en', then the first non-empty value, then ''.
String localeName(Map<String, dynamic>? nameMap, String languageCode) {
  if (nameMap == null || nameMap.isEmpty) return '';
  final localized = nameMap[languageCode];
  if (localized is String && localized.isNotEmpty) return localized;
  final en = nameMap['en'];
  if (en is String && en.isNotEmpty) return en;
  for (final v in nameMap.values) {
    if (v is String && v.isNotEmpty) return v;
  }
  return '';
}

/// The label of a line's offer. In Arabic its Arabic name when the shop gave
/// one; otherwise its name when that is written in the app's language
/// (Arabic letters for Arabic, none for English), else [fallback], so a
/// screen never mixes the two languages. Same as the customer app.
String offerLabel(String? offerName, String languageCode, String fallback,
    {String? nameAr}) {
  final ar = nameAr?.trim() ?? '';
  if (languageCode == 'ar' && ar.isNotEmpty) return ar;
  final name = offerName?.trim() ?? '';
  if (name.isEmpty) return fallback;
  final arabicName = RegExp(r'[؀-ۿ]').hasMatch(name);
  return arabicName == (languageCode == 'ar') ? name : fallback;
}
