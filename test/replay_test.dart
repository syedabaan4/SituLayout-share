import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/core/config.dart';
import 'package:situ_layout/core/types.dart';
import 'package:situ_layout/context/pipeline.dart';
import 'package:situ_layout/sensing/features.dart';

void main() {
  test(
    'SYNTHETIC CSV trace through real rolling extraction, fusion and smoother',
    () {
      final lines = File(
        'test/fixtures/SYNTHETIC_still_walk_still.csv',
      ).readAsLinesSync().where((l) => !l.startsWith('#')).skip(1);
      final pipeline = Pipeline(Cfg(), ManualSource());
      final outputs = <int, PipelineSnapshot>{};
      for (final line in lines) {
        final f = line.split(',');
        final ms = int.parse(f[0]);
        pipeline.add(
          AccelSample(
            ms,
            double.parse(f[1]),
            double.parse(f[2]),
            double.parse(f[3]),
          ),
        );
        if (ms > 0 && ms % 1000 == 0) outputs[ms] = pipeline.tick(ms, lux: 100);
      }
      expect(outputs[9000]!.motion, MotionClass.still);
      expect(outputs[17000]!.motion, MotionClass.walking);
      expect(
        decideMode(outputs[17000]!.smoothed, TaskDemand.menu),
        LayoutMode.reduced,
      );
      expect(
        decideMode(outputs[44000]!.smoothed, TaskDemand.menu),
        LayoutMode.full,
      );
    },
  );
}
