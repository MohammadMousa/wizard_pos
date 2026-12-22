import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/local_prefs.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalPrefs.init();
  });

  test('an order is read with the cashier\'s sign-in', () async {
    String? sent;
    final api = ApiClient(
        baseUrl: 'http://till.test',
        httpClient: MockClient((r) async {
          sent = r.headers['Authorization'];
          return http.Response(
              jsonEncode({
                'orderId': 'o1',
                'status': 'PAID',
                'subtotal': 1,
                'tax': 0,
                'total': 1,
                'currency': 'SAR',
                'items': <dynamic>[],
              }),
              200);
        }));

    final o = await api.getOrder('o1', token: 'T');

    expect(o.orderId, 'o1');
    expect(sent, 'Bearer T');
  });
}
