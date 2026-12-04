import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:wizard_pos/utils/money.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/models/return_order.dart';
import 'package:wizard_pos/screens/returns_screen.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/api_exceptions.dart';
import 'package:wizard_pos/state/auth_service.dart';

const orderId = '3f2b6c1e-8d4a-4b7e-9c11-0a1b2c3d4e5f';

Map<String, dynamic> orderJson({
  String status = 'PAID',
  bool cash = true,
  num colaReturnable = 3,
  num colaReturned = 0,
}) =>
    {
      'orderId': orderId,
      'status': status,
      'invoiceNumber': 'S1-000042',
      'paidInCash': cash,
      'lines': [
        {
          'lineId': 1,
          'productId': 7,
          'barcode': '6281',
          'nameEn': 'Cola',
          'nameAr': 'كولا',
          'soldByWeight': false,
          'quantity': 3,
          'returnedQuantity': colaReturned,
          'returnableQuantity': colaReturnable,
          'netPaid': 9.0,
          'taxPaid': 1.35,
        },
        {
          'lineId': 2,
          'productId': 8,
          'barcode': '6282',
          'nameEn': 'Cheese',
          'nameAr': 'جبنة',
          'soldByWeight': true,
          'quantity': 1.5,
          'returnedQuantity': 0,
          'returnableQuantity': 1.5,
          'netPaid': 15.0,
          'taxPaid': 2.25,
        },
      ],
    };

class FakeApi extends ApiClient {
  FakeApi() : super(baseUrl: 'http://127.0.0.1:1');

  Map<String, dynamic> order = orderJson();
  Object? orderError;
  List<InvoiceHit> hits = const [];
  Object? searchError;
  final created = <Map<String, dynamic>>[];
  final refs = <String>[];
  Object? createError; // thrown on the first N tries
  int failTimes = 0;
  bool cashResult = true;
  String? tokenSeen;

  @override
  Future<ReturnableOrder> orderReturns(String token, String id) async {
    tokenSeen = token;
    if (orderError != null) throw orderError!;
    return ReturnableOrder.fromJson(order);
  }

  @override
  Future<List<InvoiceHit>> searchInvoices(String token, String number) async {
    if (searchError != null) throw searchError!;
    return hits;
  }

  @override
  Future<ReturnResult> createReturn(String token, String id,
      {required String reason,
      String? note,
      required String clientRef,
      required List<Map<String, dynamic>> lines}) async {
    refs.add(clientRef);
    if (failTimes > 0) {
      failTimes--;
      throw createError!;
    }
    created.add({'reason': reason, 'note': note, 'lines': lines});
    return ReturnResult(
      creditNoteNumber: 'CN-S1-000007',
      total: 10.35,
      currency: 'SAR',
      refundMethod: cashResult ? 'CASH' : 'ORIGINAL_METHOD',
      refundStatus: cashResult ? 'REFUNDED' : 'PENDING_PROVIDER',
      creditNoteUrl: 'http://host/api/credit-notes/tok',
    );
  }
}

late FakeApi api;

Future<void> pump(WidgetTester tester) async {
  authService.token = 'TOK';
  api = FakeApi();
  tester.view.physicalSize = const Size(700, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(Provider<ApiClient>.value(
    value: api,
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      locale: const Locale('en'),
      home: const ReturnsScreen(),
    ),
  ));
}

Future<void> lookUp(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField).first, text);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

void main() {
  // flutter_test blocks real HTTP; one test talks to a fake server here.
  setUpAll(() => HttpOverrides.global = null);

  group('models', () {
    test('a return line estimates the refund in proportion', () {
      final l = ReturnLine.fromJson(orderJson()['lines'][0] as Map<String, dynamic>);
      expect(l.estimate(1), closeTo(3.45, 0.001)); // (9 + 1.35) / 3
      expect(l.estimate(3), closeTo(10.35, 0.001));
    });

    test('weighed goods keep their decimals', () {
      final l = ReturnLine.fromJson(orderJson()['lines'][1] as Map<String, dynamic>);
      expect(l.soldByWeight, isTrue);
      expect(l.returnableQuantity, 1.5);
    });
  });

  group('request', () {
    test('a return sends the session, the reference and the lines', () async {
      late Map<String, dynamic> sent;
      String? auth;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((req) async {
        sent = jsonDecode(await utf8.decoder.bind(req).join()) as Map<String, dynamic>;
        auth = req.headers.value('authorization');
        req.response.statusCode = 201;
        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode({
          'creditNoteNumber': 'CN-1',
          'total': 5,
          'currency': 'SAR',
          'refundMethod': 'CASH',
          'refundStatus': 'REFUNDED',
          'creditNoteUrl': 'u',
        }));
        await req.response.close();
      });
      final c = ApiClient(baseUrl: 'http://127.0.0.1:${server.port}');
      final r = await c.createReturn('T9', orderId,
          reason: 'DAMAGED',
          note: ' broken ',
          clientRef: 'rabc',
          lines: [
            {'productId': 7, 'quantity': 1, 'restock': false}
          ]);
      expect(auth, 'Bearer T9');
      expect(sent['reason'], 'DAMAGED');
      expect(sent['note'], 'broken');
      expect(sent['clientRef'], 'rabc');
      expect((sent['lines'] as List).single['restock'], false);
      expect(r.isCash, isTrue);
      expect(r.isPending, isFalse);
    });
  });

  group('screen', () {
    testWidgets('a scanned receipt link opens the order', (tester) async {
      await pump(tester);
      await lookUp(tester, 'http://host/api/invoices/$orderId');
      expect(find.text('Invoice S1-000042'), findsOneWidget);
      expect(find.text('Cola'), findsOneWidget);
      expect(find.text('Cheese'), findsOneWidget);
      expect(api.tokenSeen, 'TOK');
    });

    testWidgets('an invoice number with one match opens it', (tester) async {
      await pump(tester);
      api.hits = [
        const InvoiceHit(
            orderId: orderId, invoiceNumber: 'S1-000042', total: 24, refunded: 0)
      ];
      await lookUp(tester, 'S1-000042');
      expect(find.text('Cola'), findsOneWidget);
    });

    testWidgets('several matches are listed to choose from', (tester) async {
      await pump(tester);
      api.hits = [
        const InvoiceHit(
            orderId: orderId, invoiceNumber: 'S1-000042', total: 24, refunded: 0),
        const InvoiceHit(
            orderId: 'a', invoiceNumber: 'S1-000142', total: 5, refunded: 0),
      ];
      await lookUp(tester, '42');
      expect(find.text('Choose the invoice'), findsOneWidget);
      expect(find.text('S1-000142'), findsOneWidget);
    });

    testWidgets('no match says so', (tester) async {
      await pump(tester);
      await lookUp(tester, 'nope');
      expect(find.text('No such invoice was found.'), findsOneWidget);
    });

    testWidgets('a cashier who may not search is told to scan', (tester) async {
      await pump(tester);
      api.searchError = const UnknownApiException(403, 'Forbidden');
      await lookUp(tester, 'S1-1');
      expect(find.textContaining('Scan the code on the receipt'), findsOneWidget);
    });

    testWidgets('an unpaid order cannot be returned', (tester) async {
      await pump(tester);
      api.order = orderJson(status: 'CREATED');
      await lookUp(tester, orderId);
      expect(find.text('Only a paid order can be returned.'), findsOneWidget);
    });

    testWidgets('an order with nothing left says so', (tester) async {
      await pump(tester);
      final o = orderJson();
      for (final l in o['lines'] as List) {
        (l as Map)['returnableQuantity'] = 0;
      }
      api.order = o;
      await lookUp(tester, orderId);
      expect(find.text('Nothing is left to return on this order.'),
          findsOneWidget);
    });

    testWidgets('cash refund: lines, reason and restock reach the server',
        (tester) async {
      await pump(tester);
      await lookUp(tester, orderId);

      // two Cola back, put in the bin (not restocked)
      final plus = find.byIcon(Icons.add).first;
      await tester.tap(plus);
      await tester.pump();
      await tester.tap(plus);
      await tester.pump();
      expect(find.text('About ${formatMoney(6.9, null)}'), findsWidgets); // the line and the total
      await tester.tap(find.text('Put back in stock').first);
      await tester.pump();

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Damaged').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Refund'));
      await tester.tap(find.text('Refund'));
      await tester.pumpAndSettle();
      expect(find.text('Take this return?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Refund').last);
      await tester.pumpAndSettle();

      expect(api.created.single['reason'], 'DAMAGED');
      final line = (api.created.single['lines'] as List).single as Map;
      expect(line['productId'], 7);
      expect(line['quantity'], 2);
      expect(line['restock'], false);
      expect(find.text('Return recorded'), findsOneWidget);
      expect(find.text('Credit note CN-S1-000007'), findsOneWidget);
      expect(find.text('Give the customer ${formatMoney(10.35, 'SAR')} in cash'), findsOneWidget);
    });

    testWidgets('card refund: shows that it stays pending', (tester) async {
      await pump(tester);
      api.order = orderJson(cash: false);
      api.cashResult = false;
      await lookUp(tester, orderId);
      expect(find.text('Refunded to the original payment (card or online)'),
          findsOneWidget);
      await tester.tap(find.byIcon(Icons.add).first);
      await tester.pump();
      await tester.ensureVisible(find.text('Refund'));
      await tester.tap(find.text('Refund'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Refund').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('stays pending'), findsOneWidget);
      expect(find.textContaining('Give the customer'), findsNothing);
    });

    testWidgets('nothing chosen: no refund is sent', (tester) async {
      await pump(tester);
      await lookUp(tester, orderId);
      await tester.ensureVisible(find.text('Refund'));
      await tester.tap(find.text('Refund'));
      await tester.pumpAndSettle();
      expect(find.text('Choose at least one item to return.'), findsOneWidget);
      expect(api.refs, isEmpty);
    });

    testWidgets('quantity cannot go above what is left', (tester) async {
      await pump(tester);
      api.order = orderJson(colaReturnable: 1, colaReturned: 2);
      await lookUp(tester, orderId);
      expect(find.text('Can return: 1 · Returned already: 2'), findsOneWidget);
      final plus = find.byIcon(Icons.add).first;
      await tester.tap(plus);
      await tester.pump();
      expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.add).first)
          .onPressed, isNull);
    });

    testWidgets('lost answer: retry uses the same reference', (tester) async {
      await pump(tester);
      api.createError = const NetworkException('timeout');
      api.failTimes = 1;
      await lookUp(tester, orderId);
      await tester.tap(find.byIcon(Icons.add).first);
      await tester.pump();
      await tester.ensureVisible(find.text('Refund'));
      await tester.tap(find.text('Refund'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Refund').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('not confirmed'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      await tester.ensureVisible(find.text('Try again'));
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Refund').last);
      await tester.pumpAndSettle();
      expect(api.refs.length, 2);
      expect(api.refs[0], api.refs[1],
          reason: 'the server must see the same reference so it cannot refund twice');
      expect(find.text('Return recorded'), findsOneWidget);
    });

    testWidgets('changing the selection after a lost answer is a new return',
        (tester) async {
      await pump(tester);
      api.createError = const NetworkException('timeout');
      api.failTimes = 1;
      await lookUp(tester, orderId);
      await tester.tap(find.byIcon(Icons.add).first);
      await tester.pump();
      await tester.ensureVisible(find.text('Refund'));
      await tester.tap(find.text('Refund'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Refund').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add).first); // now 2
      await tester.pump();
      await tester.ensureVisible(find.text('Refund'));
      await tester.tap(find.text('Refund'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Refund').last);
      await tester.pumpAndSettle();
      expect(api.refs[0], isNot(api.refs[1]));
    });
  });
}
