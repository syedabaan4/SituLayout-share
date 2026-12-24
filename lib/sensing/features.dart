import 'dart:math';
import '../core/config.dart';
import '../core/types.dart';

const motionAlgorithmVersion = 'legacy-v1';

class AccelSample {
  const AccelSample(this.ms, this.x, this.y, this.z);
  final int ms;
  final double x, y, z;
  double get magnitude => sqrt(x * x + y * y + z * z);
}

class Features {
  const Features(this.std, this.cadence, this.peaks, this.samples, this.valid);
  final double std, cadence;
  final int peaks, samples;
  final bool valid;
}

Features extractFeatures(List<AccelSample> samples, Cfg cfg) {
  final expected = cfg.d('windowSec') * 1000 / cfg.d('sensorPeriodMs');
  if (samples.length < expected * .8) {
    return Features(0, 0, 0, samples.length, false);
  }
  final m = samples.map((s) => s.magnitude).toList();
  final mean = m.reduce((a, b) => a + b) / m.length;
  final v = m.map((x) => x - mean).toList();
  final std = sqrt(v.fold<double>(0, (s, x) => s + x * x) / v.length);
  var peaks = 0, lastPeak = -1000000000;
  for (var i = 1; i < v.length - 1; i++) {
    if (v[i] > cfg.d('peakMin') &&
        v[i] > v[i - 1] &&
        v[i] >= v[i + 1] &&
        samples[i].ms - lastPeak >= cfg.i('peakMinSpacingMs')) {
      peaks++;
      lastPeak = samples[i].ms;
    }
  }
  return Features(std, peaks / cfg.d('windowSec'), peaks, samples.length, true);
}

MotionClass classifyMotion(Features f, Cfg cfg) {
  if (!f.valid) return MotionClass.other;
  if (f.std < cfg.d('stillStdMax')) return MotionClass.still;
  if (f.std >= cfg.d('runStdMin') && f.cadence > cfg.d('runCadenceMin')) {
    return MotionClass.running;
  }
  if (f.std >= cfg.d('walkStdMin') &&
      f.cadence >= cfg.d('walkCadenceMin') &&
      f.cadence <= cfg.d('walkCadenceMax')) {
    return MotionClass.walking;
  }
  return MotionClass.other;
}
