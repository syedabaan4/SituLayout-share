import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/core/config.dart';
import 'package:situ_layout/context/pipeline.dart';
import 'package:situ_layout/context/adaptation_controller.dart';
import 'package:situ_layout/logging/file_store.dart';
import 'package:situ_layout/logging/event_log.dart';
import 'package:situ_layout/sensing/calibration_recorder.dart';
import 'package:situ_layout/sensing/features.dart';

void main() {
  test(
    'recorder always persists raw samples, features, labels and config',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'situ_calibration_test',
      );
      final store = FileStore();
      await store.init(dir);
      final cfg = Cfg(), clock = Stopwatch()..start();
      final r = CalibrationRecorder(cfg, store, clock),
          a = AdaptationController(cfg, EventLog());
      await r.start(
        participantId: '999',
        deviceNote: 'SYNTHETIC TEST DEVICE',
        holdStyle: 'test',
        selectedLabel: 'still_seated',
        duration: 30,
        synthetic: true,
      );
      final p = Pipeline(cfg, ManualSource());
      for (var i = 0; i < 150; i++) {
        final s = AccelSample(i * 20, 0, 0, 0);
        r.raw(s);
        p.add(s);
      }
      r.snapshot(p.tick(3000), a);
      await r.stop(interrupted: true);
      final files = await store.files();
      expect(files.length, 3);
      final raw = files.firstWhere((f) => f.path.endsWith('_raw.csv'));
      expect(await store.count(raw), 150);
      expect(await raw.readAsString(), contains('SYNTHETIC TEST DEVICE'));
      expect(
        await files
            .firstWhere((f) => f.path.endsWith('_features.csv'))
            .readAsString(),
        contains('applied_mode'),
      );
      expect(
        await files.firstWhere((f) => f.path.endsWith('.json')).readAsString(),
        contains('interrupted'),
      );
      r.dispose();
      a.dispose();
      store.dispose();
      await dir.delete(recursive: true);
    },
  );
}
