import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/models/auth_session.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/auth_service.dart';
import 'package:wizard_pos/state/store_config_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalPrefs.init();
    await storeConfigService.resetForServerChange();
  });

  test('the terminal branch is saved on the device', () async {
    await authService.adoptKeptToken('T',
        AuthSession.fromJson({'terminalId': 9, 'storeId': 7}));

    expect(LocalPrefs.storeId, 7);
  });

  test('the store list is asked with the session, and an activated terminal '
      'never takes another branch', () async {
    await LocalPrefs.saveTerminal(token: 'TT', terminalId: 9);
    authService.token = 'T';
    authService.sessionStoreId = null;
    String? sent;
    final api = ApiClient(
        baseUrl: 'http://till.test',
        httpClient: MockClient((r) async {
          sent = r.headers['Authorization'];
          return http.Response(
              jsonEncode([
                {'id': 1, 'name': 'other'}
              ]),
              200);
        }));

    await authService.resolveDefaultStore(api);

    expect(sent, 'Bearer T');
    expect(storeConfigService.storeId, isNull);
  });
}
