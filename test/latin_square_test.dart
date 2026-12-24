import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/study/design.dart';

void main() {
  test('each condition once per position, every ordered pair exactly once', () {
    final pairs = <String>{};
    for (var col = 0; col < 4; col++) {
      expect(latinSquare.map((r) => r[col]).toSet().length, 4);
    }
    for (final row in latinSquare) {
      expect(row.toSet().length, 4);
      for (var i = 0; i < 3; i++) {
        expect(pairs.add('${row[i]}${row[i + 1]}'), true);
      }
    }
    expect(pairs.length, 12);
    expect(conditionOrder(5).first.code, 'A');
  });
  test(
    '16 participant rotations cross all sets and keep targets in first two',
    () {
      for (final task in taskSets) {
        expect(task.featured.take(2), contains(task.target));
      }
      for (var c = 0; c < 4; c++) {
        expect(
          {
            for (final p in [1, 5, 9, 13]) taskFor(p, c).id,
          }.length,
          4,
        );
      }
    },
  );
}
