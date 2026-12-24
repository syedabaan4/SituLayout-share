import 'dart:async';
import 'dart:math';
import '../core/config.dart';
import 'event_log.dart';

class _Tap {
  _Tap(this.start, this.order, this.context);
  final Map<String, Object?> context;
  final Point start;
  final int order;
  double moved = 0;
  String? target;
  bool up = false;
  Timer? timer;
}

/// One classified event per pointer; drags take precedence over target hits.
class TapTracker {
  TapTracker(this.cfg, this.log);
  final Cfg cfg;
  final EventLog log;
  final Map<int, _Tap> _taps = {};
  final counts = <String, int>{'hit': 0, 'miss': 0, 'drag': 0};
  int _order = 0;
  void down(int id, Point p) {
    _taps[id]?.timer?.cancel();
    _taps[id] = _Tap(p, _order++, {...?log.metadata?.call()});
    log.record('pointer_down', x: p.x, y: p.y, detail: {'pointer': id});
  }

  void move(int id, Point p) {
    final t = _taps[id];
    if (t != null) {
      t.moved = max(
        t.moved,
        sqrt(pow(p.x - t.start.x, 2) + pow(p.y - t.start.y, 2)),
      );
    }
  }

  void up(int id, Point p, {bool cancelled = false}) {
    move(id, p);
    final t = _taps[id];
    if (t == null) return;
    t.up = true;
    if (cancelled) t.moved = cfg.d('dragThresholdDp') + 1;
    log.record(
      'pointer_up',
      x: p.x,
      y: p.y,
      detail: {'pointer': id, 'cancelled': cancelled},
    );
    t.timer = Timer(cfg.ms('missTapGraceMs'), () => _finish(id));
  }

  void hit(String target) {
    final candidates = _taps.values.where((t) => t.target == null).toList()
      ..sort((a, b) => b.order.compareTo(a.order));
    if (candidates.isNotEmpty) {
      candidates.first.target = target;
    } else {
      // Accessibility/keyboard activation has no pointer and is not a tap denominator.
      log.record('hit', target: target, detail: {'semantic': true});
    }
  }

  void _finish(int id) {
    final t = _taps.remove(id);
    if (t == null) return;
    t.timer?.cancel();
    final kind = t.moved > cfg.d('dragThresholdDp')
        ? 'drag'
        : t.target != null
        ? 'hit'
        : 'miss';
    counts[kind] = counts[kind]! + 1;
    log.record(
      kind,
      target: t.target ?? '',
      x: t.start.x,
      y: t.start.y,
      detail: {'pointer': id, 'distance_dp': t.moved},
      context: t.context,
    );
  }

  void flush() {
    for (final id in _taps.keys.toList()) {
      _finish(id);
    }
  }

  void dispose() => flush();
}
