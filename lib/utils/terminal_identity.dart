import '../l10n/generated/app_localizations.dart';
import '../services/local_prefs.dart';
import 'locale_name.dart';

/// The branch's display name in [languageCode], falling back to its saved
/// name. Empty when nothing is saved.
String branchLabel(String languageCode, {Map<String, dynamic>? fallbackDisplay}) {
  final shown = localeName(
      LocalPrefs.branchDisplayName ?? fallbackDisplay, languageCode);
  return shown.isNotEmpty ? shown : (LocalPrefs.branchName ?? '');
}

/// The name the manager gave this terminal (its Arabic name on an Arabic
/// screen, when it has one), or "Terminal N" without one. Empty when the
/// device is not activated.
String terminalLabel(AppLocalizations l10n) {
  final ar = LocalPrefs.terminalNameAr;
  if (l10n.localeName.startsWith('ar') && ar != null && ar.isNotEmpty) {
    return ar;
  }
  final name = LocalPrefs.terminalName;
  if (name != null && name.isNotEmpty) return name;
  final no = LocalPrefs.terminalNo ?? LocalPrefs.terminalId;
  return no == null ? '' : l10n.topTerminal('$no');
}

/// The company's name, in Arabic on an Arabic screen when it has one.
String companyLabel(String languageCode) {
  final ar = LocalPrefs.companyNameAr;
  if (languageCode == 'ar' && ar != null && ar.isNotEmpty) return ar;
  return LocalPrefs.companyName ?? '';
}

/// "Company · Branch · Terminal", leaving out the parts that are unknown.
String terminalSummary(AppLocalizations l10n, String languageCode) => [
      companyLabel(languageCode),
      branchLabel(languageCode),
      terminalLabel(l10n),
    ].where((s) => s.isNotEmpty).join(' · ');
