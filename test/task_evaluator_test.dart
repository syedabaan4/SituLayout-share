import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/data/cart_state.dart';
import 'package:situ_layout/study/design.dart';
import 'package:situ_layout/study/task_evaluator.dart';

void main() {
  test(
    'exact target, qty, normalized note, no extra line and correct defaults',
    () {
      final c = CartState()
        ..add(1)
        ..quantity(1, 3)
        ..setNote('  NO Onions  ');
      expect(taskCorrect(c, taskSets.first), true);
      c.quantity(1, 2);
      expect(taskCorrect(c, taskSets.first), false);
      c.quantity(1, 3);
      c.setNote('Extra sauce');
      expect(taskCorrect(c, taskSets.first), false);
      c.setNote('No onions');
      c.add(2);
      expect(taskCorrect(c, taskSets.first), false);
      c.quantity(2, 0);
      c.changeAddress();
      expect(taskCorrect(c, taskSets.first), false);
      c.changeAddress();
      c.changePayment();
      expect(taskCorrect(c, taskSets.first), false);
      c.dispose();
    },
  );
  test(
    'milestones first achievement in causal order and no duplicate emissions',
    () {
      final c = CartState(), m = Milestones(), t = taskSets.first;
      c.setNote(t.note);
      expect(m.observe(c, t), isEmpty);
      c.add(1);
      expect(m.observe(c, t), ['milestone_item_added']);
      c.quantity(1, 3);
      expect(m.observe(c, t), ['milestone_qty_3', 'milestone_note_set']);
      expect(m.observe(c, t), isEmpty);
      c.dispose();
    },
  );
}
