import 'package:flutter/foundation.dart';
import 'menu.dart';

class CartState extends ChangeNotifier {
  final Map<int, int> lines = {};
  String note = '', address = 'Home', payment = 'Cash on Delivery';
  String promo = '';
  int tipPercent = 0;
  int orderNumber = 1041;
  Map<String, Object>? lastOrder;
  int get count => lines.values.fold(0, (a, b) => a + b);
  double get subtotal =>
      lines.entries.fold(0, (a, e) => a + itemById(e.key).price * e.value);
  double get discount =>
      promo.trim().toUpperCase() == 'LOCAL10' ? subtotal * .1 : 0;
  double get tip => subtotal * tipPercent / 100;
  double get total => subtotal - discount + tip;
  void setPromo(String value) {
    promo = value;
    notifyListeners();
  }

  void setTip(int value) {
    tipPercent = value;
    notifyListeners();
  }

  void add(int id) {
    lines[id] = (lines[id] ?? 0) + 1;
    notifyListeners();
  }

  void quantity(int id, int value) {
    if (value <= 0) {
      lines.remove(id);
    } else {
      lines[id] = value;
    }
    notifyListeners();
  }

  void setNote(String value) {
    note = value;
    notifyListeners();
  }

  void changeAddress() {
    address = address == 'Home' ? 'Office' : 'Home';
    notifyListeners();
  }

  void changePayment() {
    payment = payment == 'Cash on Delivery' ? 'Card' : 'Cash on Delivery';
    notifyListeners();
  }

  void cycleSettings() {
    if ((address == 'Home' && payment == 'Cash on Delivery') ||
        (address == 'Office' && payment == 'Card')) {
      changeAddress();
    } else {
      changePayment();
    }
  }

  Map<String, Object> snapshot() => {
    'lines': Map<int, int>.from(lines),
    'note': note,
    'address': address,
    'payment': payment,
    'total': total,
    'promo': promo,
    'tipPercent': tipPercent,
  };
  void place() {
    lastOrder = snapshot();
    orderNumber++;
    notifyListeners();
  }

  void undo() {
    final s = lastOrder;
    if (s == null) return;
    lines
      ..clear()
      ..addAll(Map<int, int>.from(s['lines']! as Map));
    note = s['note']! as String;
    address = s['address']! as String;
    payment = s['payment']! as String;
    promo = s['promo']! as String;
    tipPercent = s['tipPercent']! as int;
    lastOrder = null;
    notifyListeners();
  }

  void reset() {
    lines.clear();
    note = '';
    address = 'Home';
    payment = 'Cash on Delivery';
    promo = '';
    tipPercent = 0;
    lastOrder = null;
    notifyListeners();
  }
}
