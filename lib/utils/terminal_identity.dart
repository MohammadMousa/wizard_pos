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

/// The name the manager gave this terminal, or "Terminal N" without one.
/// Empty when the device is not activated.
String terminalLabel(AppLocalizations l10n) {
  final name = LocalPrefs.terminalName;
  if (name != null && name.isNotEmpty) return name;
  final no = LocalPrefs.terminalNo ?? LocalPrefs.terminalId;
  return no == null ? '' : l10n.topTerminal('$no');
}

/// "Company · Branch · Terminal", leaving out the parts that are unknown.
String terminalSummary(AppLocalizations l10n, String languageCode) => [
      LocalPrefs.companyName ?? '',
      branchLabel(languageCode),
      terminalLabel(l10n),
    ].where((s) => s.isNotEmpty).join(' · ');
