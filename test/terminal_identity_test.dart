import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/utils/terminal_identity.dart';
import 'package:flutter/widgets.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalPrefs.init();
  });

  final en = lookupAppLocalizations(const Locale('en'));
  final ar = lookupAppLocalizations(const Locale('ar'));

  test('activation saves the branch display name and the terminal name',
      () async {
    final r = TerminalActivation.fromJson({
      'terminalId': 9,
      'terminalNo': 3,
      'organizationId': 2,
      'storeName': 'malqa',
      'storeDisplayName': {'en': 'Al Malqa – Riyadh', 'ar': 'الملقا – الرياض'},
      'terminalName': 'Counter 2',
      'companyName': 'Diwan Coffee',
      'terminalToken': 'TT',
    });
    await LocalPrefs.saveTerminal(
        token: r.terminalToken,
        terminalId: r.terminalId,
        terminalNo: r.terminalNo,
        companyName: r.companyName,
        branchName: r.storeName,
        branchDisplayName: r.storeDisplayName,
        terminalName: r.terminalName);

    expect(terminalSummary(en, 'en'),
        'Diwan Coffee · Al Malqa – Riyadh · Counter 2');
    expect(terminalSummary(ar, 'ar'),
        'Diwan Coffee · الملقا – الرياض · Counter 2');
  });

  test('without a terminal name or display name it falls back', () async {
    await LocalPrefs.saveTerminal(
        token: 'TT', terminalId: 9, terminalNo: 3, branchName: 'Main');
    expect(terminalLabel(en), 'Terminal 3');
    expect(branchLabel('en'), 'Main');
    expect(terminalSummary(en, 'en'), 'Main · Terminal 3');
  });

  test('deactivating forgets the names', () async {
    await LocalPrefs.saveTerminal(
        token: 'TT',
        terminalId: 9,
        branchDisplayName: {'en': 'X'},
        terminalName: 'Counter 2');
    await LocalPrefs.clearTerminal();
    expect(LocalPrefs.terminalName, isNull);
    expect(LocalPrefs.branchDisplayName, isNull);
  });
}
