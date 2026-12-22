import 'package:flutter/foundation.dart';

import '../models/company_brand.dart';
import '../services/api_client.dart';
import '../services/local_prefs.dart';
import '../theme/company_themes.dart';
import 'theme_service.dart';

/// The company this till sells for: its name, logo and look. It comes from
/// the server's public brand and is kept on the device, so a till that starts
/// without a connection still shows the company, not Wizard.
class BrandService extends ChangeNotifier {
  CompanyBrand? _brand;

  CompanyBrand? get brand => _brand;
  String? get logoUrl => _brand?.logoUrl;
  String? get themeKey => _brand?.themeKey;
  CompanyTheme? get look => CompanyTheme.of(_brand?.themeKey);

  /// The company's name in [languageCode]; empty until it is known.
  String nameIn(String languageCode) => _brand?.nameIn(languageCode) ?? '';

  void load() {
    _set(CompanyBrand.fromJson(LocalPrefs.companyBrand));
  }

  /// Reads the brand for [code] (default: the company code this till signed
  /// in with). A failed call keeps what is already known.
  Future<void> refresh(ApiClient api, {String? code}) async {
    final c = (code ?? LocalPrefs.companyCode ?? '').trim();
    if (c.isEmpty) return;
    try {
      final fresh = await api.publicBrand(c);
      if (fresh == null) return;
      await LocalPrefs.setCompanyBrand(fresh.toJson());
      _set(fresh);
    } catch (_) {
      // Offline or a hiccup: the saved brand stays.
    }
  }

  /// This device leaves its company (new server, revoked terminal).
  Future<void> clear() async {
    await LocalPrefs.setCompanyBrand(null);
    _set(null);
  }

  void _set(CompanyBrand? b) {
    _brand = b;
    themeService.setCompanyDefault(CompanyTheme.defaultMode(b?.themeKey));
    notifyListeners();
  }
}

final brandService = BrandService();
