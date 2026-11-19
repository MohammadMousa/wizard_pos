import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/api_exceptions.dart';

Map<String, dynamic> _order() => {
      'orderId': 'o1',
      'status': 'PAID',
      'subtotal': 8.7,
      'tax': 1.3,
      'total': 10.0,
      'items': <dynamic>[],
    };

void main() {
  group('pay request', () {
    test('cash sends the method and the tendered amount, reads the change',
        () async {
      Map<String, dynamic>? sent;
      String? auth;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((req) async {
        sent = jsonDecode(await utf8.decoder.bind(req).join())
            as Map<String, dynamic>;
        auth = req.headers.value('authorization');
        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode({
          'paid': true,
          'status': 'PAID',
          'order': _order(),
          'changeDue': 10.0,
        }));
        await req.response.close();
      });
      final api = ApiClient(baseUrl: 'http://127.0.0.1:${server.port}');
      final r = await api.pay('o1', method: 'cash', tendered: 20, token: 'T1');
      expect(auth, 'Bearer T1',
          reason: 'the backend needs the cashier session');
      expect(sent!['method'], 'cash');
      expect(sent!['tendered'], 20);
      expect(r.paid, isTrue);
      expect(r.changeDue, 10.0);
    });

    test('too little cash: the backend message comes through', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((req) async {
        await utf8.decoder.bind(req).join();
        req.response.statusCode = 400;
        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode({
          'message': 'The cash received (5) is less than the order total (10)'
        }));
        await req.response.close();
      });
      final api = ApiClient(baseUrl: 'http://127.0.0.1:${server.port}');
      try {
        await api.pay('o1', method: 'cash', tendered: 5);
        fail('should throw');
      } on ApiException catch (e) {
        expect(e.message, contains('less than the order total'));
      }
    });
  });
}
