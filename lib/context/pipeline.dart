import '../core/config.dart';
import '../core/types.dart';
import '../sensing/features.dart';
import 'smoother.dart';

class ManualSource {
  Availability hands = Availability.available, vision = Availability.available;
  bool ignoreSensors = false;
  void reset() {
    hands = Availability.available;
    vision = Availability.available;
    ignoreSensors = false;
  }
}

class PipelineSnapshot {
  const PipelineSnapshot(
    this.timestampMs,
    this.motion,
    this.features,
    this.lux,
    this.raw,
    this.smoothed,
  );
  final int timestampMs;
  final MotionClass motion;
  final Features features;
  final double? lux;
  final ChannelState raw, smoothed;
}

class Pipeline {
  Pipeline(this.cfg, this.manual)
    : hands = ChannelSmoother(cfg),
      vision = ChannelSmoother(cfg);
  final Cfg cfg;
  final ManualSource manual;
  final ChannelSmoother hands, vision;
  final List<AccelSample> _samples = [];
  void add(AccelSample sample) {
    _samples.add(sample);
    final cutoff = sample.ms - (cfg.d('windowSec') * 1000).round();
    _samples.removeWhere((s) => s.ms <= cutoff);
  }

  PipelineSnapshot tick(int ms, {double? lux}) {
    final cutoff = ms - (cfg.d('windowSec') * 1000).round();
    _samples.removeWhere((s) => s.ms <= cutoff);
    final f = extractFeatures(_samples, cfg),
        motion = classifyMotion(extractFeatures(_samples, cfg), cfg);
    final h = motion == MotionClass.running
        ? Availability.unavailable
        : motion == MotionClass.walking
        ? Availability.affected
        : Availability.available;
    final v = motion == MotionClass.running
        ? Availability.affected
        : motion == MotionClass.walking
        ? Availability.slightlyAffected
        : Availability.available;
    final l = lux == null
        ? Availability.available
        : lux >= cfg.d('luxGlare')
        ? Availability.affected
        : lux >= cfg.d('luxBright') || lux <= cfg.d('luxDark')
        ? Availability.slightlyAffected
        : Availability.available;
    final raw = ChannelState(
      hands: manual.ignoreSensors ? manual.hands : worst(h, manual.hands),
      vision: manual.ignoreSensors
          ? manual.vision
          : worst(worst(v, l), manual.vision),
    );
    return PipelineSnapshot(
      ms,
      motion,
      f,
      lux,
      raw,
      ChannelState(hands: hands.add(raw.hands), vision: vision.add(raw.vision)),
    );
  }
}
