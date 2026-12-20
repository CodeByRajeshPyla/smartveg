import 'package:flutter_test/flutter_test.dart';
import 'package:vegbill/models/bill_item.dart';
import 'package:vegbill/utils/money.dart';

void main() {
  test('weighed item: 1.486 kg tomato at ₹45/kg = ₹66.87', () {
    const item = BillItem(
      name: 'Tomato',
      unit: 'kg',
      unitPricePaise: 4500,
      quantity: 1486,
    );
    expect(item.totalPaise, 6687);
    expect(item.totalLabel, '₹66.87');
  });

  test('piece item: 4 lemons at ₹5 each = ₹20.00', () {
    const item = BillItem(
      name: 'Lemon',
      unit: 'pc',
      unitPricePaise: 500,
      quantity: 4,
    );
    expect(item.totalPaise, 2000);
  });

  test('rounds to the nearest paisa', () {
    // 333 g x 4500 = 1498500 -> 1498.5 paise -> rounds up to 1499
    const item = BillItem(
      name: 'Tomato',
      unit: 'kg',
      unitPricePaise: 4500,
      quantity: 333,
    );
    expect(item.totalPaise, 1499);
  });

  test('formatRupees pads paise to two digits', () {
    expect(formatRupees(6687), '₹66.87');
    expect(formatRupees(1405), '₹14.05');
    expect(formatRupees(0), '₹0.00');
  });
}
