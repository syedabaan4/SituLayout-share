// SYNTHETIC only: exercise new calibration analysis with real Dart pipeline output.
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/context/pipeline.dart';
import 'package:situ_layout/core/config.dart';
import 'package:situ_layout/core/types.dart';
import 'package:situ_layout/sensing/features.dart';

void main() {
  test(
    'export SYNTHETIC legacy-v1 features for offline parity and CLI checks',
    () async {
      final lines = File(
        'test/fixtures/SYNTHETIC_still_walk_still.csv',
      ).readAsLinesSync().where((l) => !l.startsWith('#')).skip(1);
      for (var person = 1; person <= 4; person++) {
        final cfg = Cfg(), p = Pipeline(Cfg(), ManualSource());
        final rows = <String>[
          '# SYNTHETIC Dart replay; no human evidence',
          't_ms,participant_id,hold_style,label,label_onset_ms,std,cadence,peaks,samples,valid,motion_class,applied_mode,motion_algorithm',
        ];
        String? lastLabel;
        var onset = 0;
        for (final line in lines) {
          final fields = line.split(','), ms = int.parse(line.split(',').first);
          final label = fields[4];
          if (label != lastLabel) {
            onset = ms;
            lastLabel = label;
          }
          p.add(
            AccelSample(
              ms,
              double.parse(fields[1]),
              double.parse(fields[2]),
              double.parse(fields[3]),
            ),
          );
          if (ms == 0 || ms % 1000 != 0) continue;
          final s = p.tick(ms, lux: 100);
          final f = s.features;
          rows.add(
            [
              ms,
              person,
              'SYNTHETIC_hold',
              label,
              onset,
              f.std,
              f.cadence,
              f.peaks,
              f.samples,
              f.valid,
              s.motion.name,
              decideMode(s.smoothed, TaskDemand.menu).name,
              motionAlgorithmVersion,
            ].join(','),
          );
        }
        final folder = Directory(
          'artifacts/SYNTHETIC_legacy_replay/${person == 4 ? 'held_out' : 'tuning'}',
        );
        await folder.create(recursive: true);
        final prefix = '${folder.path}/SYNTHETIC_replay_P$person';
        await File(
          '${prefix}_features.csv',
        ).writeAsString('${rows.join('\n')}\n');
        await File('${prefix}_metadata.json').writeAsString(
          jsonEncode({
            'kind': 'SYNTHETIC',
            'motion_algorithm': motionAlgorithmVersion,
            'interrupted': false,
            'cfg': cfg.values,
          }),
        );
      }
    },
  );
}
