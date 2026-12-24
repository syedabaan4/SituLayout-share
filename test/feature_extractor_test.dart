import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/core/config.dart';
import 'package:situ_layout/sensing/features.dart';

List<AccelSample> sine(double hz, double amplitude, {int durationMs = 3000}) =>
    [
      for (var ms = 0; ms < durationMs; ms += 20)
        AccelSample(
          ms,
          amplitude + .2 + amplitude * sin(2 * pi * hz * ms / 1000),
          0,
          0,
        ),
    ];
void main() {
  test('flat magnitude has zero std and peaks', () {
    final f = extractFeatures([
      for (var ms = 0; ms < 3000; ms += 20) AccelSample(ms, 0, 0, 0),
    ], Cfg());
    expect(f.std, closeTo(0, 1e-10));
    expect(f.peaks, 0);
    expect(f.valid, true);
  });
  test('2 Hz amplitude 3 with offset has cadence 2', () {
    final f = extractFeatures(sine(2, 3), Cfg());
    expect(f.cadence, closeTo(2, .34));
    expect(f.std, closeTo(3 / sqrt(2), .05));
  });
  test('peak spacing and incomplete-window discard', () {
    final f = extractFeatures(sine(8, 3), Cfg());
    expect(f.peaks, lessThanOrEqualTo(10));
    expect(extractFeatures(sine(2, 3, durationMs: 1000), Cfg()).valid, false);
  });
}
