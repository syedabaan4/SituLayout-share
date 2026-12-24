import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Numeric keys deliberately share one editor, persistence and audit schema.
class Cfg {
  Cfg([Map<String, num>? overrides]) : values = {...defaults, ...?overrides};
  static const defaults = <String, num>{
    'sensorPeriodMs': 20,
    'windowSec': 3.0,
    'hopSec': 1.0,
    'peakMin': 1.0,
    'peakMinSpacingMs': 300,
    'stillStdMax': 0.15,
    'walkStdMin': 0.6,
    'walkCadenceMin': 1.0,
    'walkCadenceMax': 2.8,
    'runStdMin': 3.0,
    'runCadenceMin': 2.8,
    'luxGlare': 10000,
    'luxBright': 2000,
    'luxDark': 5,
    'smoothWindow': 5,
    'majorityNeeded': 3,
    'exitStablePredictions': 5,
    'bannerMs': 5000,
    'pinFullSeconds': 60,
    'layoutAnimMs': 200,
    'touchLockReleaseMs': 150,
    'missTapGraceMs': 300,
    'dragThresholdDp': 18,
    'undoOrderSeconds': 10,
  };
  final Map<String, num> values;
  double d(String key) => values[key]!.toDouble();
  int i(String key) => values[key]!.toInt();
  Duration ms(String key) => Duration(milliseconds: i(key));
  String? validate(Map<String, num> v) {
    if (v.length != defaults.length || !defaults.keys.every(v.containsKey)) {
      return 'All configuration keys are required.';
    }
    if (v.values.any((n) => !n.isFinite || n < 0)) {
      return 'Use finite, nonnegative numbers.';
    }
    const integers = [
      'sensorPeriodMs',
      'peakMinSpacingMs',
      'smoothWindow',
      'majorityNeeded',
      'exitStablePredictions',
      'bannerMs',
      'pinFullSeconds',
      'layoutAnimMs',
      'touchLockReleaseMs',
      'missTapGraceMs',
      'undoOrderSeconds',
    ];
    if (integers.any((k) => v[k] != v[k]!.round())) {
      return 'Timing/count fields require integers.';
    }
    if (v['sensorPeriodMs']! < 20 ||
        v['windowSec']! < 1 ||
        v['hopSec']! < 0.1 ||
        v['smoothWindow']! < 1 ||
        v['majorityNeeded']! < 1 ||
        v['exitStablePredictions']! < 1 ||
        v['undoOrderSeconds']! < 1) {
      return 'Period >=20 ms, window >=1 s, hop >=0.1 s; counts and undo >=1.';
    }
    if (v['majorityNeeded']! > v['smoothWindow']! ||
        v['exitStablePredictions']! > v['smoothWindow']!) {
      return 'Counts must fit the smoother window.';
    }
    if (v['walkCadenceMin']! > v['walkCadenceMax']! ||
        v['luxDark']! >= v['luxBright']! ||
        v['luxBright']! > v['luxGlare']!) {
      return 'Check cadence and lux ordering.';
    }
    return null;
  }

  Future<void> save() =>
      SharedPreferencesAsync().setString('cfg', jsonEncode(values));
  Future<void> load() async {
    final saved = await SharedPreferencesAsync().getString('cfg');
    if (saved == null) return;
    try {
      final parsed = {
        ...defaults,
        // Discard retired rhythm-v2 keys without losing other saved settings.
        ...(Map<String, num>.from(jsonDecode(saved) as Map)
          ..removeWhere((key, _) => !defaults.containsKey(key))),
      };
      if (validate(parsed) == null) values.addAll(parsed);
    } on FormatException {
      return;
    } on TypeError {
      return;
    }
  }
}
