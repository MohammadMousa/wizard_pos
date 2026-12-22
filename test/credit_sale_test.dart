import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/models/credit_customer.dart';
import 'package:wizard_pos/models/order.dart';
import 'package:wizard_pos/models/pay_result.dart';
import 'package:wizard_pos/models/payment_method.dart';
import 'package:wizard_pos/services/api_client.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/auth_service.dart';
import 'package:wizard_pos/state/order_flow_controller.dart';
import 'package:wizard_pos/models/subscription_notice.dart';
import 'package:wizard_pos/state/permission_service.dart';
import 'package:wizard_pos/state/subscription_service.dart';
import 'package:wizard_pos/state/store_config_service.dart';
import 'package:wizard_pos/widgets/payment_dialog.dart';

Map<String, dynamic> _order(String status) => {
      'orderId': 'o1',
      'status': status,
      'subtotal': 11.9,
      'tax': 1.8,
      'total': 13.7,
      'currency': 'SAR',
      'displayId': 42,
      'items': <dynamic>[],
    };

class _Api extends ApiClient {
  _Api() : super(baseUrl: 'http://127.0.0.1:1');
  Map<String, Object?>? payed;

  @override
  Future<List<PaymentMethod>> getPaymentMethods(
          {required String mode, int? storeId, String? token}) async =>
      const [
        PaymentMethod(
            id: 1,
            key: 'cash',
            displayName: {'en': 'Cash'},
            provider: 'CASH',
            offlineCapable: false,
            sortOrder: 0),
        PaymentMethod(
            id: 2,
            key: 'credit',
            displayName: {'en': 'On account'},
            provider: 'CREDIT',
            offlineCapable: false,
            sortOrder: 1),
      ];

  @override
  Future<List<CreditCustomer>> searchCreditCustomers(String q,
          {String? token}) async =>
      const [CreditCustomer(id: 12, name: 'Salem', owed: 5, available: 50)];

  @override
  Future<PayResult> pay(String orderId,
      {String? simulateOutcome,
      String? method,
      double? tendered,
      double? amount,
      int? customerId,
      String? token}) async {
    payed = {'method': method, 'customerId': customerId, 'amount': amount};
    return PayResult(
        paid: true, status: 'PAID', order: WahaOrder.fromJson(_order('PAID')));
  }
}

Future<_Api> _open(WidgetTester tester, {required bool allowed}) async {
  SharedPreferences.setMockInitialValues({});
  await LocalPrefs.init();
  authService.token = 'TOK';
  authService.sessionStoreId = 3;
  permissionService.update(allowed ? {'SELL_ON_CREDIT'} : <String>{});
  final api = _Api();
  final flow = OrderFlowController(api)
    ..orderId = 'o1'
    ..order = WahaOrder.fromJson(_order('CREATED'));
  tester.view.physicalSize = const Size(1000, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: api),
      ChangeNotifierProvider<OrderFlowController>.value(value: flow),
      ChangeNotifierProvider.value(value: storeConfigService),
    ],
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      locale: const Locale('en'),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showPaymentDialog(context,
              order: WahaOrder.fromJson(_order('CREATED'))),
          child: const Text('pay'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('pay'));
  await tester.pumpAndSettle();
  return api;
}

void main() {
  testWidgets('on account is offered only with the permission', (tester) async {
    await _open(tester, allowed: false);
    expect(find.text('Cash'), findsWidgets);
    expect(find.text('On account'), findsNothing);
  });

  testWidgets('on account is hidden when the plan lacks it, even if allowed',
      (tester) async {
    addTearDown(() => subscriptionService.apply(null));
    subscriptionService.apply(SubscriptionNotice.fromJson(
        {'state': 'ACTIVE', 'features': ['REPORTS']}));
    await _open(tester, allowed: true);
    expect(find.text('Cash'), findsWidgets);
    expect(find.text('On account'), findsNothing);
  });

  testWidgets('a sale on account sends the chosen customer', (tester) async {
    final api = await _open(tester, allowed: true);
    await tester.tap(find.text('On account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose customer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'sal');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salem'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complete sale'));
    await tester.pumpAndSettle();
    expect(api.payed,
        {'method': 'credit', 'customerId': 12, 'amount': null});
  });
}
