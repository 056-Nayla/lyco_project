import 'package:flutter/foundation.dart';

import 'api.dart';

/// Keranjang belanja (id produk → qty).
class Cart extends ChangeNotifier {
  final Map<int, int> _qty = {};

  int qtyOf(int id) => _qty[id] ?? 0;
  int get count => _qty.values.fold(0, (a, b) => a + b);

  int total(List<Product> catalog) {
    var t = 0;
    for (final p in catalog) {
      t += p.price * qtyOf(p.id);
    }
    return t;
  }

  void setQty(int id, int qty) {
    if (qty <= 0) {
      _qty.remove(id);
    } else {
      _qty[id] = qty.clamp(1, 99);
    }
    notifyListeners();
  }

  void clear() {
    _qty.clear();
    notifyListeners();
  }

  bool get isEmpty => _qty.isEmpty;
  bool get isNotEmpty => _qty.isNotEmpty;

  List<Map<String, dynamic>> toOrderItems(List<Product> catalog) => [
    for (final p in catalog)
      if (qtyOf(p.id) > 0)
        {
          'id': p.id,
          'name': p.name,
          'price': p.price,
          'qty': qtyOf(p.id),
          'image': p.image,
          'category': p.category,
        },
  ];
}
