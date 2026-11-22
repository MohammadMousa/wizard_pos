import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_pos/models/cart_item.dart';
import 'package:wizard_pos/state/held_sales_service.dart';

void main() {
  test('holding keeps a copy of the items, newest first, and can delete', () {
    final service = HeldSalesService();
    final cart = [
      CartItem(productId: 1, name: {'en': 'Cola'}, quantity: 2),
      CartItem(productId: 2, name: {'en': 'Rice'}, quantity: 1.5, soldByWeight: true),
    ];
    service.hold(items: cart, note: ' Ahmed ', coupon: 'SAVE', total: 12.5, currency: 'EGP');
    cart.clear(); // the next customer reuses the same list
    service.hold(items: [CartItem(productId: 3, name: {'en': 'Tea'}, quantity: 1)],
        note: '', coupon: null, total: 3, currency: 'EGP');

    expect(service.count, 2);
    expect(service.sales.first.items.single.productId, 3); // newest first
    final first = service.sales.last;
    expect(first.note, 'Ahmed');
    expect(first.items.length, 2);
    expect(first.items.last.soldByWeight, isTrue);
    expect(first.coupon, 'SAVE');

    service.remove(first.id);
    expect(service.count, 1);
  });

  test('a held sale survives being written out and read back', () {
    final h = HeldSale(
      id: 'a',
      heldAt: DateTime(2026, 11, 21, 10, 30),
      note: 'x',
      items: [CartItem(productId: 9, name: {'ar': 'شاي'}, quantity: 3)],
      coupon: null,
      total: 7.25,
      currency: 'EGP',
    );
    final back = HeldSale.fromJson(h.toJson());
    expect(back.items.single.name['ar'], 'شاي');
    expect(back.items.single.quantity, 3);
    expect(back.total, 7.25);
  });
}
