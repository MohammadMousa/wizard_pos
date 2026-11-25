import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/config/connection_settings.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/api_exceptions.dart';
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

  Future<HttpServer> serve(
      void Function(HttpRequest req, String body) handle) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((req) async {
      final body = await utf8.decoder.bind(req).join();
      req.response.headers.contentType = ContentType.json;
      handle(req, body);
      await req.response.close();
    });
    return server;
  }

  /// Points the app's own client at the test server (a client given an
  /// explicit address never sends the terminal credential).
  Future<void> useServer(HttpServer s) async {
    await LocalPrefs.setCustomConnection(
        CustomConnection(scheme: 'http', host: '127.0.0.1', port: s.port));
    await LocalPrefs.setCustomConnectionEnabled(true);
  }

  test('first sign-in sends the device, not ids, and keeps the new credential',
      () async {
    Map<String, dynamic>? sent;
    String? header;
    final server = await serve((req, body) {
      if (req.uri.path != '/api/pos/auth/login') {
        req.response.write('[]');
        return;
      }
      header = req.headers.value('X-Terminal-Token');
      sent = jsonDecode(body) as Map<String, dynamic>;
      req.response.write(
          '{"token":"T1","employeeId":5,"employeeName":"Sara","roleName":"CASHIER","organizationId":2,"permissions":["X"],"stores":[],"terminalId":4,"terminalNo":2,"storeId":3,"storeName":"Main","companyName":"Acme","terminalToken":"TT9","selfRegistered":true}');
    });
    final auth = AuthService();
    await auth.login(
        ApiClient(baseUrl: 'http://127.0.0.1:${server.port}'), 'sara', '1234',
        companyCode: 'acme');

    expect(header, isNull);
    expect(sent!['deviceId'], LocalPrefs.deviceId);
    expect(sent!['companyCode'], 'acme');
    expect(sent!.containsKey('terminalId'), isFalse);
    expect(sent!.containsKey('organizationId'), isFalse);
    expect(LocalPrefs.terminalToken, 'TT9');
    expect(LocalPrefs.companyName, 'Acme');
    expect(LocalPrefs.branchName, 'Main');
    expect(LocalPrefs.terminalNo, 2);
    expect(auth.isLoggedIn, isTrue);
    expect(LocalPrefs.authToken, 'T1');
    // The PIN is nowhere in storage.
    final prefs = await SharedPreferences.getInstance();
    expect(
        prefs.getKeys().any((k) => (prefs.get(k) ?? '').toString().contains('1234')),
        isFalse);
  });

  test('with a credential the sign-in sends only username and PIN plus the header',
      () async {
    Map<String, dynamic>? sent;
    String? header;
    final server = await serve((req, body) {
      if (req.uri.path != '/api/pos/auth/login') {
        req.response.write('[]');
        return;
      }
      header = req.headers.value('X-Terminal-Token');
      sent = jsonDecode(body) as Map<String, dynamic>;
      req.response.write(
          '{"token":"T2","employeeId":5,"employeeName":"Sara","organizationId":2,"permissions":[],"stores":[],"terminalId":4,"storeId":3}');
    });
    await useServer(server);
    await LocalPrefs.saveTerminal(token: 'TT9', terminalId: 4, organizationId: 2);
    final auth = AuthService();
    await auth.login(ApiClient(), 'sara', '1234');

    expect(header, 'TT9');
    expect(sent!['username'], 'sara');
    expect(sent!.containsKey('deviceId'), isFalse);
    expect(sent!.containsKey('terminalId'), isFalse);
    expect(sent!.containsKey('companyCode'), isFalse);
  });

  test('activation turns the code into a credential', () async {
    Map<String, dynamic>? sent;
    final server = await serve((req, body) {
      sent = jsonDecode(body) as Map<String, dynamic>;
      req.response.write(
          '{"terminalId":4,"terminalNo":2,"organizationId":2,"storeId":3,"storeName":"Main","companyName":"Acme","currency":"EGP","terminalToken":"TT9"}');
    });
    final r = await ApiClient(baseUrl: 'http://127.0.0.1:${server.port}')
        .activateTerminal('ABCDEFGH', deviceId: 'd1', deviceName: 'Tab');
    expect(sent, containsPair('code', 'ABCDEFGH'));
    expect(sent, containsPair('deviceId', 'd1'));
    expect(r.terminalToken, 'TT9');
    expect(r.storeName, 'Main');
  });

  test('activation errors keep the server code', () async {
    final cases = {400: 'CODE_INVALID', 410: 'CODE_EXPIRED', 409: 'CODE_USED', 429: 'RATE_LIMITED'};
    for (final e in cases.entries) {
      final server = await serve((req, body) {
        req.response.statusCode = e.key;
        req.response.write('{"error":"${e.value}","message":"x"}');
      });
      final api = ApiClient(baseUrl: 'http://127.0.0.1:${server.port}');
      await expectLater(
          api.activateTerminal('A', deviceId: 'd', deviceName: 'n'),
          throwsA(isA<TerminalSetupException>()
              .having((x) => x.code, 'code', e.value)));
    }
  });

  test('a revoked terminal is forgotten and the call fails', () async {
    final server = await serve((req, body) {
      req.response.statusCode = 401;
      req.response.write('{"error":"TERMINAL_REVOKED","message":"gone"}');
    });
    await useServer(server);
    await LocalPrefs.saveTerminal(token: 'TT9', terminalId: 4, organizationId: 2);
    var told = false;
    ApiClient.onTerminalRevoked = () => told = true;
    addTearDown(() => ApiClient.onTerminalRevoked = null);
    await expectLater(
        ApiClient().getDeployment(),
        throwsA(isA<TerminalSetupException>()
            .having((x) => x.code, 'code', 'TERMINAL_REVOKED')));
    expect(told, isTrue);
  });

  test('self-registration off and a revoked device send the cashier to the code screen',
      () async {
    for (final code in ['SELF_REGISTRATION_OFF', 'TERMINAL_REVOKED']) {
      final server = await serve((req, body) {
        req.response.statusCode = 403;
        req.response.write('{"error":"$code","message":"m"}');
      });
      await expectLater(
          AuthService().login(
              ApiClient(baseUrl: 'http://127.0.0.1:${server.port}'), 'a', '1'),
          throwsA(isA<TerminalSetupException>()
              .having((x) => x.needsCodeActivation, 'needsCode', isTrue)));
    }
  });

  test('forgetting the terminal clears it and keeps the device id', () async {
    final id = LocalPrefs.deviceId;
    await LocalPrefs.saveTerminal(token: 'TT9', terminalId: 4, organizationId: 2);
    await AuthService().forgetTerminal();
    expect(LocalPrefs.terminalToken, isNull);
    expect(LocalPrefs.terminalId, isNull);
    expect(LocalPrefs.deviceId, id);
  });
}
