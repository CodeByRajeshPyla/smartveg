import '../utils/money.dart';

// One line on the bill: what was sold, how much, and its price.
class BillItem {
  const BillItem({
    required this.name,
    required this.unit,
    required this.unitPricePaise,
    required this.quantity,
  });

  final String name;
  final String unit; // 'kg' | 'pc' | 'bun'
  final int unitPricePaise; // price frozen at the moment of billing
  final int quantity; // grams for kg items, a count for pc / bun items

  bool get isWeighed => unit == 'kg';

  // Whole-number maths only, rounded to the nearest paisa:
  // 1486 g x 4500 paise/kg = 6687000 -> (6687000 + 500) ~/ 1000 = 6687 paise
  int get totalPaise => isWeighed
      ? (quantity * unitPricePaise + 500) ~/ 1000
      : quantity * unitPricePaise;

  String get quantityLabel => isWeighed
      ? '${(quantity / 1000).toStringAsFixed(3)} kg'
      : '$quantity $unit';

  String get totalLabel => formatRupees(totalPaise);

  BillItem withQuantity(int newQuantity) => BillItem(
        name: name,
        unit: unit,
        unitPricePaise: unitPricePaise,
        quantity: newQuantity,
      );
}
