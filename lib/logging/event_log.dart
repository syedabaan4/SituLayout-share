import 'dart:convert';
import 'package:flutter/foundation.dart';

String csvRow(Iterable<Object?> values) =>
    '${values.map((v) {
      final s = v?.toString() ?? '';
      return '"${s.replaceAll('"', '""')}"';
    }).join(',')}\n';

const eventColumns = [
  'ts_ms',
  't_rel_ms',
  'participant_id',
  'condition_index',
  'interface',
  'context',
  'task_set',
  'screen',
  'event',
  'target_id',
  'x',
  'y',
  'layout_mode',
  'hands',
  'vision',
  'detail',
];
const sensorColumns = [
  'ts_ms',
  't_rel_ms',
  'participant_id',
  'condition_index',
  'interface',
  'context',
  'task_set',
  'motion_class',
  'std',
  'cadence',
  'lux',
  'raw_hands',
  'raw_vision',
  'hands',
  'vision',
  'would_be_mode',
  'applied_mode',
];

class EventLog {
  final Stopwatch clock = Stopwatch();
  final List<Map<String, Object?>> rows = [];
  Map<String, Object?> Function()? metadata;
  void Function(Map<String, Object?> row)? onEvent;
  int get elapsed => clock.elapsedMilliseconds;
  void startTask() => clock
    ..reset()
    ..start();
  void record(
    String event, {
    String target = '',
    double? x,
    double? y,
    Object? detail,
    Map<String, Object?>? context,
  }) {
    final row = <String, Object?>{
      'ts_ms': DateTime.now().millisecondsSinceEpoch,
      't_rel_ms': elapsed,
      ...?metadata?.call(),
      ...?context,
      'event': event,
      'target_id': target,
      'x': x,
      'y': y,
      'detail': detail is String
          ? detail
          : detail == null
          ? ''
          : jsonEncode(detail),
    };
    rows.add(row);
    // Memory is diagnostic only. Disk writers receive every row independently.
    if (rows.length > 2000) rows.removeAt(0);
    onEvent?.call(row);
  }

  String encode(Map<String, Object?> row) =>
      csvRow(eventColumns.map((k) => row[k]));
}

@immutable
class Point {
  const Point(this.x, this.y);
  final double x, y;
}
