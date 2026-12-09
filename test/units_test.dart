import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_pos/models/cart_item.dart';
import 'package:wizard_pos/models/product.dart';
import 'package:wizard_pos/models/product_unit.dart';

const carton = ProductUnit(id: 9, name: 'Carton', nameAr: 'كرتون', factor: 12);

CartItem line({ProductUnit? unit, double q = 1}) => CartItem(
    productId: 5, name: const {'en': 'Cola'}, quantity: q, unit: unit, units: const [carton]);

void main() {
  test('a unit line is sent with its unit and counts base pieces', () {
    final c = line(unit: carton, q: 2);
    expect(c.toOrderLine()['unitId'], 9);
    expect(c.toOrderLine()['quantity'], 2);
    expect(c.baseQuantity, 24);
    expect(line().toOrderLine().containsKey('unitId'), false);
  });

  test('the same unit adds up, another unit collapses to pieces', () {
    final c = line(unit: carton, q: 2)..addQuantity(1, carton);
    expect(c.quantity, 3);
    expect(c.unit?.id, 9);
    c.addQuantity(5, null);
    expect(c.unit, isNull);
    expect(c.quantity, 41);
  });

  test('switching unit keeps the amount only when it comes out whole', () {
    final c = line(q: 24)..switchUnit(carton);
    expect(c.quantity, 2);
    final d = line(q: 20)..switchUnit(carton);
    expect(d.quantity, 1);
    final e = line(unit: carton, q: 2)..switchUnit(null);
    expect(e.quantity, 24);
  });

  test('a held cart keeps its unit', () {
    final back = CartItem.fromJson(line(unit: carton, q: 2).toJson());
    expect(back.unit?.id, 9);
    expect(back.units.length, 1);
  });

  test('the barcode lookup tells which unit was scanned', () {
    final p = Product.fromJson({
      'id': 5,
      'barcode': '111',
      'name': {'en': 'Cola'},
      'price': 1.0,
      'units': [
        {'id': 9, 'name': 'Carton', 'factor': 12, 'active': true},
        {'id': 10, 'name': 'Old', 'factor': 6, 'active': false},
      ],
      'scannedUnit': {'id': 9, 'name': 'Carton', 'factor': 12},
    });
    expect(p.units.map((u) => u.id), [9]);
    expect(p.scannedUnit?.id, 9);
  });
}
