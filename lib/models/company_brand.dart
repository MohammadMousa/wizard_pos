import 'dart:convert';

/// A company's public face: its name in each language, its logo and the look
/// it chose. Read before sign-in and kept on the device.
class CompanyBrand {
  final String code;
  final String nameEn;
  final String nameAr;
  final String? logoUrl;
  final String? themeKey;

  const CompanyBrand({
    required this.code,
    required this.nameEn,
    required this.nameAr,
    this.logoUrl,
    this.themeKey,
  });

  String nameIn(String languageCode) {
    final first = languageCode == 'ar' ? nameAr : nameEn;
    if (first.isNotEmpty) return first;
    return nameEn.isNotEmpty ? nameEn : nameAr;
  }

  String toJson() => jsonEncode({
        'code': code,
        'nameEn': nameEn,
        'nameAr': nameAr,
        'logoUrl': logoUrl,
        'themeKey': themeKey,
      });

  static CompanyBrand? fromJson(String? text) {
    if (text == null) return null;
    try {
      final j = jsonDecode(text);
      if (j is! Map) return null;
      return CompanyBrand(
        code: '${j['code'] ?? ''}',
        nameEn: '${j['nameEn'] ?? ''}',
        nameAr: '${j['nameAr'] ?? ''}',
        logoUrl: j['logoUrl'] as String?,
        themeKey: j['themeKey'] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}
