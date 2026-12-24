import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/core/config.dart';
import 'package:situ_layout/core/types.dart';
import 'package:situ_layout/sensing/features.dart';
import 'feature_extractor_test.dart' show sine;

void main() {
  test('still, walking, running and uncertain noise', () {
    final c = Cfg();
    expect(
      classifyMotion(extractFeatures(sine(0, 0), c), c),
      MotionClass.still,
    );
    expect(
      classifyMotion(extractFeatures(sine(1.8, 2), c), c),
      MotionClass.walking,
    );
    expect(
      classifyMotion(extractFeatures(sine(3.2, 5), c), c),
      MotionClass.running,
    );
    expect(
      classifyMotion(const Features(.4, .3, 1, 150, true), c),
      MotionClass.other,
    );
    expect(
      classifyMotion(const Features(5, 2, 6, 10, false), c),
      MotionClass.other,
    );
  });
}
