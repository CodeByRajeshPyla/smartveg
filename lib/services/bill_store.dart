import 'package:flutter/foundation.dart';

import '../models/bill_item.dart';
import '../models/product.dart';

// The bill being built right now, shared by the Weigh and Cart screens.
class BillStore extends ChangeNotifier {
  final List<BillItem> items = [];

  int get totalPaise => items.fold(0, (sum, item) => sum + item.totalPaise);

  // A weighed item: the weight is captured at the moment of the tap.
  void addWeighed(Product p, double grams) {
    items.add(BillItem(
      name: p.name,
      unit: p.unit,
      unitPricePaise: p.pricePaise,
      quantity: grams.round(),
    ));
    notifyListeners();
  }

  // A piece / bunch item: each tap adds one more to the same line.
  void addPiece(Product p) {
    final i = items.indexWhere((item) => item.name == p.name);
    if (i >= 0) {
      items[i] = items[i].withQuantity(items[i].quantity + 1);
    } else {
      items.add(BillItem(
        name: p.name,
        unit: p.unit,
        unitPricePaise: p.pricePaise,
        quantity: 1,
      ));
    }
    notifyListeners();
  }

  void removeAt(int index) {
    items.removeAt(index);
    notifyListeners();
  }

  void clear() {
    items.clear();
    notifyListeners();
  }
}

// The single shared bill for the whole app.
final bill = BillStore();
