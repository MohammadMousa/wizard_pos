import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_pos/models/pay_result.dart';
import 'package:wizard_pos/models/pos_user.dart';
import 'package:wizard_pos/state/held_sales_service.dart';
import 'package:wizard_pos/models/cart_item.dart';

Map<String, dynamic> _order(String status, {num paid = 0}) => {
      'orderId': 'o1',
      'status': status,
      'total': 100,
      'items': [],
      'amountPaid': paid,
      'customerName': 'Sara Ali',
    };

void main() {
  test('a part that does not finish the order reads as partial', () {
    final r = PayResult.fromJson({
      'paid': false,
      'status': 'PARTIAL',
      'order': _order('CREATED', paid: 40),
      'changeDue': 0,
      'amountPaid': 40,
      'remaining': 60,
    });
    expect(r.paid, isFalse);
    expect(r.partial, isTrue);
    expect(r.amountPaid, 40);
    expect(r.remaining, 60);
    expect(r.order.amountPaid, 40);
    expect(r.order.customerName, 'Sara Ali');
  });

  test('a finished order is paid and not partial', () {
    final r = PayResult.fromJson({
      'paid': true,
      'status': 'PAID',
      'order': _order('PAID', paid: 100),
      'changeDue': 5,
    });
    expect(r.paid, isTrue);
    expect(r.partial, isFalse);
    expect(r.changeDue, 5);
  });

  test('a customer shows the name, else the username', () {
    expect(const PosUser(username: 'sara', name: 'Sara Ali').label, 'Sara Ali');
    expect(const PosUser(username: 'sara', name: ' ').label, 'sara');
    expect(const PosUser(username: 'sara').label, 'sara');
  });

  test('a held cart keeps its customer', () {
    final h = HeldSale(
      id: 'a',
      heldAt: DateTime(2026, 11, 22),
      note: '',
      items: [CartItem(productId: 1, name: {'en': 'Tea'}, quantity: 1)],
      coupon: null,
      customer: const PosUser(username: 'sara', name: 'Sara Ali', phone: '0100'),
      total: 5,
      currency: 'EGP',
    );
    final back = HeldSale.fromJson(h.toJson());
    expect(back.customer?.username, 'sara');
    expect(back.customer?.phone, '0100');
  });
}
