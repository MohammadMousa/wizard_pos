import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_pos/models/auth_session.dart';
import 'package:wizard_pos/services/api_client.dart';

void main() {
  test('invoice lookup uses the till endpoint and reads the reply', () async {
    Uri? seen;
    String? auth;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((req) async {
      seen = req.uri;
      auth = req.headers.value('authorization');
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode({
        'orderId': 'o1',
        'invoiceNumber': 'INV-7',
        'total': 12.5,
        'currency': 'SAR',
        'createdAt': '2026-11-19T10:00:00Z',
        'refunded': 2.5,
        'returnable': false,
      }));
      await req.response.close();
    });
    final api = ApiClient(baseUrl: 'http://127.0.0.1:${server.port}');
    final hits = await api.searchInvoices('T1', 'INV-7');
    expect(seen!.path, '/api/pos/orders/lookup');
    expect(seen!.queryParameters['invoice'], 'INV-7');
    expect(auth, 'Bearer T1');
    expect(hits.single.refunded, 2.5);
    expect(hits.single.returnable, isFalse);
  });

  test('no such order gives an empty list', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((req) async {
      req.response.statusCode = 404;
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode({'message': 'Order not found'}));
      await req.response.close();
    });
    final api = ApiClient(baseUrl: 'http://127.0.0.1:${server.port}');
    expect(await api.searchInvoices('T1', 'x'), isEmpty);
  });

  test('login reply carries the branch name and currency', () {
    final s = AuthSession.fromJson({
      'storeId': 3,
      'storeName': 'Main',
      'storeDisplayName': {'en': 'Main branch', 'ar': 'الفرع'},
      'currency': 'SAR',
    });
    expect(s.currency, 'SAR');
    expect(s.storeDisplayName!['en'], 'Main branch');
  });
}
