import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/core/config.dart';
import 'package:situ_layout/core/types.dart';
import 'package:situ_layout/context/smoother.dart';
import 'package:situ_layout/context/pipeline.dart';

void main() {
  const free = Availability.available, bad = Availability.affected;
  test('entry in three votes, exit only with five stable predictions', () {
    final s = ChannelSmoother(Cfg());
    expect(s.add(bad), free);
    expect(s.add(bad), free);
    expect(s.add(bad), bad);
    for (var i = 0; i < 4; i++) {
      expect(s.add(free), bad);
    }
    expect(s.add(free), free);
  });
  test('alternating different impairment levels never gets three votes', () {
    final s = ChannelSmoother(Cfg());
    for (var i = 0; i < 30; i++) {
      expect(s.add(Availability.values[i % 4]), free);
    }
  });
  test(
    'channel independence, floors, ignore sensors, missing lux and other',
    () {
      final manual = ManualSource()..hands = bad;
      final p = Pipeline(Cfg(), manual);
      for (var i = 1; i <= 3; i++) {
        p.tick(i * 1000);
      }
      expect(p.hands.current, bad);
      expect(p.vision.current, free);
      manual
        ..ignoreSensors = true
        ..vision = Availability.unavailable;
      for (var i = 4; i <= 6; i++) {
        p.tick(i * 1000, lux: 0);
      }
      expect(p.vision.current, Availability.unavailable);
      final clear = Pipeline(Cfg(), ManualSource());
      expect(clear.tick(1000).raw.hands, free);
      expect(clear.tick(2000).raw.vision, free);
    },
  );
}
