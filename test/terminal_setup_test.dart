import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/auth_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalPrefs.init();
  });

  test('terminal and organization numbers are saved on the device', () async {
    expect(LocalPrefs.terminalId, isNull);
    expect(LocalPrefs.organizationId, isNull);
    await LocalPrefs.setTerminal(terminalId: 4, organizationId: 2);
    expect(LocalPrefs.terminalId, 4);
    expect(LocalPrefs.organizationId, 2);
  });

  test('signing in without a terminal set up is refused before any request',
      () async {
    final auth = AuthService();
    expect(() => auth.login(ApiClient(baseUrl: 'http://127.0.0.1:1'), 'a', '1'),
        throwsStateError);
  });

  test('cashier login sends the terminal, keeps only the token', () async {
    Map<String, dynamic>? sent;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((req) async {
      final body = await utf8.decoder.bind(req).join();
      req.response.headers.contentType = ContentType.json;
      if (req.uri.path == '/api/pos/auth/login') {
        sent = jsonDecode(body) as Map<String, dynamic>;
        req.response.write(
            '{"token":"T1","employeeId":5,"employeeName":"Sara","roleName":"CASHIER","organizationId":2,"permissions":["X"],"stores":[],"terminalId":4,"storeId":3}');
      } else {
        req.response.write('[]');
      }
      await req.response.close();
    });
    await LocalPrefs.setTerminal(terminalId: 4, organizationId: 2);
    final auth = AuthService();
    await auth.login(
        ApiClient(baseUrl: 'http://127.0.0.1:${server.port}'), 'sara', '1234');

    expect(sent!['terminalId'], 4);
    expect(sent!['organizationId'], 2);
    expect(sent!['pinCode'], '1234');
    expect(auth.isLoggedIn, isTrue);
    expect(auth.displayName, 'Sara');
    expect(auth.terminalId, 4);
    expect(auth.sessionStoreId, 3);
    expect(LocalPrefs.authToken, 'T1');
    // The PIN is nowhere in storage.
    final prefs = await SharedPreferences.getInstance();
    expect(
        prefs.getKeys().any((k) => (prefs.get(k) ?? '').toString().contains('1234')),
        isFalse);
  });
}
