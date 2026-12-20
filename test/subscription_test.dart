import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/models/subscription_notice.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/api_exceptions.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/subscription_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalPrefs.init();
    subscriptionService.apply(null);
  });

  test('no block means everything is allowed', () {
    expect(subscriptionService.suspended, isFalse);
    expect(subscriptionService.allows('CUSTOMER_CREDIT'), isTrue);
  });

  test('features and suspension are remembered after a restart', () {
    subscriptionService.apply(SubscriptionNotice.fromJson(
        {'state': 'SUSPENDED', 'warning': 'SUSPENDED', 'features': []}));
    final again = SubscriptionService()..load();
    expect(again.suspended, isTrue);
    expect(again.allows('CUSTOMER_CREDIT'), isFalse);
  });

  test('a refusal reads as the till\'s own text', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((req) async {
      req.response.statusCode = 403;
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode(
          {'error': 'FEATURE_NOT_IN_PLAN', 'message': 'server text'}));
      await req.response.close();
    });
    final api = ApiClient(baseUrl: 'http://127.0.0.1:${server.port}');
    await expectLater(
        api.pay('o1', method: 'credit', token: 'T1'),
        throwsA(isA<SubscriptionRefusedException>()
            .having((e) => e.message, 'message', contains('plan'))));
  });

  test('a suspended company cannot start a sale', () async {
    subscriptionService.markSuspended();
    final api = ApiClient(baseUrl: 'http://127.0.0.1:1');
    await expectLater(
        api.createOrder('o1', const []),
        throwsA(isA<SubscriptionRefusedException>()
            .having((e) => e.code, 'code', 'SUBSCRIPTION_SUSPENDED')));
  });
}
