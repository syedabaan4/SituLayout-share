import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/core/config.dart';
import 'package:situ_layout/logging/event_log.dart';
import 'package:situ_layout/logging/tap_tracker.dart';

void main() {
  testWidgets('hit grace, miss and drag precedence, one classification each', (
    tester,
  ) async {
    final log = EventLog(), t = TapTracker(Cfg(), EventLog());
    log.startTask();
    t.down(1, const Point(0, 0));
    t.up(1, const Point(0, 0));
    await tester.pump(const Duration(milliseconds: 250));
    t.hit('test.target');
    await tester.pump(const Duration(milliseconds: 51));
    expect(t.counts['hit'], 1);
    t.down(2, const Point(1, 1));
    t.up(2, const Point(1, 1));
    await tester.pump(const Duration(milliseconds: 301));
    expect(t.counts['miss'], 1);
    t.down(3, const Point(0, 0));
    t.move(3, const Point(30, 0));
    t.hit('dragged.button');
    t.up(3, const Point(0, 0));
    await tester.pump(const Duration(milliseconds: 301));
    expect(t.counts['drag'], 1);
    t.dispose();
    log.clock.stop();
  });
  test('CSV escapes commas, quotes and newlines, fixed header counts', () {
    final log = EventLog();
    log.record('example', detail: 'Hello, "reader"\nnext line');
    final encoded = log.encode(log.rows.single);
    expect(encoded, contains('"Hello, ""reader""\nnext line"'));
    expect(eventColumns.length, 16);
    expect(sensorColumns.length, 17);
    final fields = RegExp(
      r'"(?:[^"]|"")*"(?=,|\n|$)',
      dotAll: true,
    ).allMatches(encoded);
    expect(fields.length, 16);
  });
  test(
    'delayed classification retains pointer-down context after navigation',
    () {
      var screen = 'menu';
      final log = EventLog()
        ..metadata = () => {'screen': screen, 'condition_index': 0};
      final t = TapTracker(Cfg(), log);
      t.down(1, const Point(20, 20));
      screen = 'item';
      t.hit('menu.card.1');
      t.up(1, const Point(20, 20));
      t.flush();
      expect(log.rows.last['screen'], 'menu');
      expect(log.rows.last['target_id'], 'menu.card.1');
      t.dispose();
    },
  );
  test('task relative timestamp uses monotonic stopwatch', () async {
    final log = EventLog();
    log.startTask();
    log.record('task_start');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    log.record('task_end');
    expect(
      log.rows.last['t_rel_ms'] as int,
      greaterThanOrEqualTo(log.rows.first['t_rel_ms'] as int),
    );
    expect(log.elapsed, greaterThanOrEqualTo(5));
    log.clock.stop();
  });
}
