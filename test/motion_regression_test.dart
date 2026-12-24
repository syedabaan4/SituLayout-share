// SYNTHETIC only: software regression coverage, never empirical evidence.
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/core/config.dart';
import 'package:situ_layout/core/types.dart';
import 'package:situ_layout/context/pipeline.dart';
import 'package:situ_layout/sensing/features.dart';
import 'feature_extractor_test.dart' show sine;

void main() {
  test('original thresholds classify without rhythm or confirmation gates', () {
    final cfg = Cfg();
    expect(motionAlgorithmVersion, 'legacy-v1');
    expect(cfg.d('walkStdMin'), .6);
    expect(cfg.d('walkCadenceMin'), 1);
    expect(cfg.d('walkCadenceMax'), 2.8);
    expect(cfg.values.containsKey('walkConfirmWindows'), false);
    // The original rule uses std/cadence even without regular peak evidence.
    expect(
      classifyMotion(const Features(.6, 1, 3, 150, true), cfg),
      MotionClass.walking,
    );
    final p = Pipeline(cfg, ManualSource());
    for (final sample in sine(1.8, 2)) {
      p.add(sample);
    }
    expect(p.tick(3000).motion, MotionClass.walking);
  });

  test(
    'SYNTHETIC still/walking/stop/running uses original smoother and demand policy',
    () {
      final p = Pipeline(Cfg(), ManualSource());
      final outputs = <int, PipelineSnapshot>{};
      for (var ms = 0; ms <= 65000; ms += 20) {
        final walking = ms >= 20000 && ms < 40000;
        final running = ms >= 50000;
        final hz = running ? 3.2 : 1.8;
        final amplitude = running ? 5.0 : 2.0;
        final x = walking || running
            ? amplitude + .2 + amplitude * sin(2 * pi * hz * ms / 1000)
            : .02;
        p.add(AccelSample(ms, x, 0, 0));
        if (ms % 1000 == 0) outputs[ms] = p.tick(ms, lux: 100);
      }
      LayoutMode menu(PipelineSnapshot s) =>
          decideMode(s.smoothed, TaskDemand.menu);
      expect(
        outputs.entries
            .where((e) => e.key < 20000)
            .every((e) => menu(e.value) == LayoutMode.full),
        true,
      );
      expect(menu(outputs[26000]!), LayoutMode.reduced);
      expect(
        decideMode(outputs[30000]!.smoothed, TaskDemand.cart),
        LayoutMode.essential,
      );
      expect(menu(outputs[48000]!), LayoutMode.full);
      expect(outputs[60000]!.motion, MotionClass.running);
      expect(menu(outputs[60000]!), LayoutMode.essential);
    },
  );
}
