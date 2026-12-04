import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/utils/money.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/models/shift.dart';
import 'package:wizard_pos/screens/shift_screen.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/api_exceptions.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/auth_service.dart';
import 'package:wizard_pos/state/permission_service.dart';
import 'package:wizard_pos/state/shift_service.dart';

Map<String, dynamic> _shiftJson({
  String status = 'OPEN',
  num expected = 150,
  num? counted,
  num? variance,
  List<Map<String, dynamic>> movements = const [],
}) =>
    {
      'id': 9,
      'storeId': 3,
      'terminalId': 2,
      'terminalName': 'Till 2',
      'cashierId': 5,
      'cashierName': 'Sara',
      'status': status,
      'openingFloat': 100,
      'cashSales': 60,
      'cashRefunds': 0,
      'paidIn': 0,
      'paidOut': 10,
      'expectedCash': expected,
      'countedCash': counted,
      'variance': variance,
      'movements': movements,
    };

/// A fake backend for the shift calls; records every request.
class _Fake {
  final requests = <String>[];
  final bodies = <Map<String, dynamic>>[];
  Map<String, dynamic> current = {'open': false};
  late HttpServer server;

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final raw = await utf8.decoder.bind(req).join();
      requests.add('${req.method} ${req.uri.path}');
      final bad = req.headers.value('authorization') == 'Bearer BAD';
      bodies.add(raw.isEmpty ? {} : jsonDecode(raw) as Map<String, dynamic>);
      req.response.headers.contentType = ContentType.json;
      switch (bad ? 'REFUSE' : '${req.method} ${req.uri.path}') {
        case 'GET /api/pos/shifts/current':
          req.response.write(jsonEncode(current));
        case 'POST /api/pos/shifts/open':
          req.response.statusCode = 201;
          req.response.write(jsonEncode(_shiftJson(expected: 100)));
        case 'POST /api/pos/shifts/current/movements':
          req.response.write(jsonEncode(_shiftJson(movements: [
            {'type': 'PAID_OUT', 'amount': 10, 'reason': 'Milk', 'by': 'sara'}
          ])));
        case 'POST /api/pos/shifts/current/close':
          req.response.write(jsonEncode(_shiftJson(
              status: 'CLOSED', counted: 140, variance: -10)));
        default:
          req.response.statusCode = 409;
          req.response.write(jsonEncode({'message': 'There is no open shift'}));
      }
      await req.response.close();
    });
  }

  ApiClient get api =>
      ApiClient(baseUrl: 'http://127.0.0.1:${server.port}');
}

void main() {
  // flutter_test blocks real HTTP (every call returns 400); these tests talk to
  // a fake server on this machine, so allow it.
  setUpAll(() => HttpOverrides.global = null);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalPrefs.init();
    authService.token = 'T';
    permissionService.update({'CASH_DRAWER'});
    shiftService.clear();
  });

  group('shift model and service', () {
    test('parses an open shift with its cash figures and movements', () {
      final st = ShiftStatus.fromJson({
        'open': true,
        'mine': true,
        'shift': _shiftJson(movements: [
          {'type': 'PAID_IN', 'amount': 5.5, 'reason': 'Change', 'by': 'x'}
        ]),
      });
      expect(st.open, isTrue);
      expect(st.mine, isTrue);
      expect(st.shift!.openingFloat, 100);
      expect(st.shift!.expectedCash, 150);
      expect(st.shift!.movements.single.isIn, isTrue);
      expect(st.shift!.countedCash, isNull);
    });

    test('no open shift', () {
      final st = ShiftStatus.fromJson({'open': false});
      expect(st.open, isFalse);
      expect(st.shift, isNull);
    });

    test('the whole drawer cycle goes through the backend', () async {
      final fake = _Fake();
      await fake.start();
      addTearDown(() => fake.server.close(force: true));
      final api = fake.api;

      await shiftService.refresh(api);
      expect(shiftService.loaded, isTrue);
      expect(shiftService.isOpen, isFalse);

      await shiftService.open(api, openingFloat: 100, clientRef: 'abc123');
      expect(fake.bodies.last['openingFloat'], 100);
      expect(fake.bodies.last['clientRef'], 'abc123');
      expect(shiftService.isOpen, isTrue);
      expect(shiftService.isMine, isTrue);

      await shiftService.movement(api,
          type: 'PAID_OUT', amount: 10, reason: 'Milk');
      expect(fake.bodies.last['type'], 'PAID_OUT');
      expect(fake.bodies.last['reason'], 'Milk');
      expect(shiftService.shift!.movements.single.reason, 'Milk');

      final closed = await shiftService.close(api, countedCash: 140);
      expect(fake.bodies.last['countedCash'], 140);
      expect(closed.variance, -10);
      expect(shiftService.isOpen, isFalse);
    });

    test('a cashier without the drawer permission is never asked', () async {
      permissionService.update({});
      final fake = _Fake();
      await fake.start();
      addTearDown(() => fake.server.close(force: true));
      await shiftService.refresh(fake.api);
      expect(fake.requests, isEmpty);
      expect(shiftService.loaded, isFalse);
    });

    test('a backend refusal comes through with its message', () async {
      final fake = _Fake();
      await fake.start();
      addTearDown(() => fake.server.close(force: true));
      try {
        await fake.api.shiftMovement('BAD',
            type: 'PAID_OUT', amount: 1, reason: 'x');
        fail('should throw');
      } on ApiException catch (e) {
        expect(e.message, 'There is no open shift');
      }
    });
  });

  group('shift screen', () {
    Future<void> pump(WidgetTester tester,
        {ShiftStatus? status, Shift? closed}) async {
      tester.view.physicalSize = const Size(700, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      shiftService.setStatusForTest(status);
      await tester.pumpWidget(Provider<ApiClient>.value(
        // Nothing listens here: the screen's own refresh just fails quietly.
        value: ApiClient(baseUrl: 'http://127.0.0.1:1'),
        child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          locale: const Locale('en'),
          home: ShiftScreen(closedForTest: closed),
        ),
      ));
      await tester.pump();
      // Let the screen's own failed refresh run out its timeout.
      await tester.pump(const Duration(seconds: 30));
    }

    testWidgets('no shift open: opening cash and an Open button',
        (tester) async {
      await pump(tester, status: const ShiftStatus(open: false));
      expect(find.text('No shift is open on this terminal'), findsOneWidget);
      expect(find.text('Open shift'), findsOneWidget);
    });

    testWidgets('open shift shows the expected cash and the buttons',
        (tester) async {
      await pump(tester,
          status: ShiftStatus.fromJson(
              {'open': true, 'mine': true, 'shift': _shiftJson()}));
      expect(find.text('Expected in the drawer'), findsOneWidget);
      expect(find.text(formatMoney(150, null)), findsOneWidget);
      expect(find.text('Put cash in'), findsOneWidget);
      expect(find.text('Take cash out'), findsOneWidget);
      expect(find.text('Close shift'), findsOneWidget);
    });

    testWidgets("another cashier's shift cannot be closed here",
        (tester) async {
      await pump(tester,
          status: ShiftStatus.fromJson(
              {'open': true, 'mine': false, 'shift': _shiftJson()}));
      expect(find.textContaining('belongs to Sara'), findsOneWidget);
      expect(find.text('Close shift'), findsNothing);
    });

    testWidgets('a cashier without the drawer permission sees why',
        (tester) async {
      permissionService.update({});
      await pump(tester);
      expect(find.textContaining('do not have permission'), findsOneWidget);
    });

    testWidgets('closed with a shortage: shows how much is missing',
        (tester) async {
      await pump(tester,
          closed: Shift.fromJson(
              _shiftJson(status: 'CLOSED', counted: 140, variance: -10)));
      expect(find.text('Shift closed'), findsOneWidget);
      expect(find.text('Short by ${formatMoney(10, null)}'), findsOneWidget);
    });

    testWidgets('closed exactly right: says it matches', (tester) async {
      await pump(tester,
          closed: Shift.fromJson(
              _shiftJson(status: 'CLOSED', counted: 150, variance: 0)));
      expect(find.text('Matches exactly'), findsOneWidget);
    });
  });
}
