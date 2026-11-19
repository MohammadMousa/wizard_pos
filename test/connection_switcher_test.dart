import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/config/app_config.dart';
import 'package:wizard_pos/config/connection_settings.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/connection_switcher.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/auth_service.dart';
import 'package:wizard_pos/state/order_flow_controller.dart';

/// Minimal stand-in for a backend: /api/config, cashier session check, stores.
/// [acceptToken] is the token /api/pos/auth/me accepts.
Future<HttpServer> fakeServer({required String acceptToken}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((req) async {
    await utf8.decoder.bind(req).join();
    req.response.headers.contentType = ContentType.json;
    switch ('${req.method} ${req.uri.path}') {
      case 'GET /api/config':
        req.response.write('{"appName":"{\\"en\\":\\"Fake\\"}"}');
      case 'GET /api/pos/auth/me':
        if (req.headers.value('authorization') == 'Bearer $acceptToken') {
          req.response.write(
              '{"employeeId":5,"username":"cash1","terminalId":2,"storeId":3,"organizationId":1,"permissions":[]}');
        } else {
          req.response.statusCode = 401;
          req.response.write('{"message":"Invalid or expired token"}');
        }
      case 'GET /api/stores':
        req.response.write('[]');
      default:
        req.response.statusCode = 404;
        req.response.write('{"message":"nope"}');
    }
    await req.response.close();
  });
  return server;
}

void main() {
  late OrderFlowController order;
  late ApiClient api;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalPrefs.init();
    await AppConfig.connection
        .save(enabled: false, custom: CustomConnection.empty);
    authService.token = 'OLD-TOKEN';
    api = ApiClient();
    order = OrderFlowController(api);
  });

  test('unreachable server: nothing changes', () async {
    final before = AppConfig.apiBaseUrl;
    final r = await ConnectionSwitcher.apply(
      customEnabled: true,
      custom: const CustomConnection(host: '127.0.0.1', port: 1),
      activeApi: api,
      order: order,
    );
    expect(r.ok, isFalse);
    expect(r.failedStep, 'server');
    expect(AppConfig.apiBaseUrl, before);
    expect(authService.token, 'OLD-TOKEN');
    expect(AppConfig.connection.customEnabled, isFalse);
  });

  test('new server accepts the token: switched and signed in still', () async {
    final server = await fakeServer(acceptToken: 'OLD-TOKEN');
    addTearDown(() => server.close(force: true));
    final custom = CustomConnection(host: '127.0.0.1', port: server.port);
    final r = await ConnectionSwitcher.apply(
      customEnabled: true,
      custom: custom,
      activeApi: api,
      order: order,
    );
    expect(r.ok, isTrue, reason: r.message);
    expect(AppConfig.apiBaseUrl, custom.url);
    expect(authService.token, 'OLD-TOKEN');
    expect(authService.terminalId, 2);
    expect(r.message, contains('kept the current sign-in'));

    // Turning OFF returns to the default and keeps the saved custom fields.
    await AppConfig.connection.setEnabled(false);
    expect(AppConfig.connection.custom, custom);
  });

  test('new server refuses the token: switched and signed out', () async {
    final server = await fakeServer(acceptToken: 'SOMETHING-ELSE');
    addTearDown(() => server.close(force: true));
    final custom = CustomConnection(host: '127.0.0.1', port: server.port);
    final r = await ConnectionSwitcher.apply(
      customEnabled: true,
      custom: custom,
      activeApi: api,
      order: order,
    );
    expect(r.ok, isTrue, reason: r.message);
    expect(AppConfig.apiBaseUrl, custom.url);
    expect(authService.token, isNull);
    expect(LocalPrefs.authToken, isNull);
    expect(r.message, contains('signed out'));
  });
}
