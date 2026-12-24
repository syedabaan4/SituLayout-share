import '../data/cart_state.dart';
import 'design.dart';

bool taskCorrect(CartState cart, StudyTask task) =>
    cart.lines.length == 1 &&
    cart.lines[task.target] == 3 &&
    cart.note.trim().toLowerCase() == task.note.trim().toLowerCase() &&
    cart.address == 'Home' &&
    cart.payment == 'Cash on Delivery';

/// Milestones are first achievement times in the required causal order.
class Milestones {
  final List<String> achieved = [];
  List<String> observe(CartState cart, StudyTask task) {
    final emitted = <String>[];
    final criteria = [
      (cart.lines[task.target] ?? 0) > 0,
      cart.lines[task.target] == 3,
      cart.note.trim().toLowerCase() == task.note.toLowerCase(),
    ];
    const names = [
      'milestone_item_added',
      'milestone_qty_3',
      'milestone_note_set',
    ];
    for (var i = 0; i < 3; i++) {
      if (achieved.length == i && criteria[i]) {
        achieved.add(names[i]);
        emitted.add(names[i]);
      }
    }
    return emitted;
  }
}
