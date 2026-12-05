import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/utils/terminal_identity.dart';
import 'package:wizard_pos/utils/locale_name.dart';
import 'package:wizard_pos/models/quote.dart';
import 'package:wizard_pos/state/auth_service.dart';
import 'package:wizard_pos/models/auth_session.dart';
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

  test('Arabic names are used on an Arabic screen, English otherwise',
      () async {
    await LocalPrefs.saveTerminal(
        token: 'TT',
        terminalId: 9,
        terminalNo: 3,
        companyName: 'Diwan Coffee',
        companyNameAr: 'ديوان كوفي',
        branchDisplayName: {'en': 'Al Malqa', 'ar': 'الملقا'},
        terminalName: 'Counter 2',
        terminalNameAr: 'الكاونتر ٢');
    expect(terminalSummary(ar, 'ar'), 'ديوان كوفي · الملقا · الكاونتر ٢');
    expect(terminalSummary(en, 'en'), 'Diwan Coffee · Al Malqa · Counter 2');
  });

  test('without Arabic names an Arabic screen falls back to English', () async {
    await LocalPrefs.saveTerminal(
        token: 'TT',
        terminalId: 9,
        companyName: 'Diwan Coffee',
        terminalName: 'Counter 2');
    expect(terminalSummary(ar, 'ar'), 'Diwan Coffee · Counter 2');
  });

  test('offer and cashier names pick Arabic only when there is one', () {
    expect(offerLabel('Breakfast Set', 'ar', 'عرض', nameAr: 'وجبة الإفطار'),
        'وجبة الإفطار');
    expect(offerLabel('Breakfast Set', 'en', 'Offer', nameAr: 'وجبة الإفطار'),
        'Breakfast Set');
    expect(offerLabel('Breakfast Set', 'ar', 'عرض'), 'عرض');
    expect(
        AppliedOffer.fromJson({'id': 1, 'name': 'X', 'nameAr': ' '})!.nameAr,
        isNull);

    final auth = AuthService()
      ..employeeName = 'Lama Al-Ghamdi'
      ..employeeNameAr = 'لمى الغامدي';
    expect(auth.displayNameIn('ar'), 'لمى الغامدي');
    expect(auth.displayNameIn('en'), 'Lama Al-Ghamdi');
    auth.employeeNameAr = null;
    expect(auth.displayNameIn('ar'), 'Lama Al-Ghamdi');
  });

  test('a restored session keeps the Arabic cashier name', () async {
    LocalPrefs.setAuthToken('T1');
    final auth = AuthService();
    await auth.resolveStartupAuth(_MeApi());
    expect(auth.displayNameIn('ar'), 'لمى الغامدي');
  });
}

/// Answers app start: the cached token is still good.
class _MeApi extends ApiClient {
  _MeApi() : super(baseUrl: 'http://127.0.0.1:1');

  @override
  Future<Map<String, String>> getConfig({int? orgId}) async => const {};

  @override
  Future<AuthSession> posMe(String token) async => AuthSession.fromJson({
        'token': token,
        'employeeName': 'Lama Al-Ghamdi',
        'employeeNameAr': 'لمى الغامدي',
      });
}
