import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/config.dart';
import '../core/types.dart';
import '../context/pipeline.dart';
import '../context/adaptation_controller.dart';
import '../logging/event_log.dart';
import '../logging/file_store.dart';
import 'sources.dart';
import 'calibration_recorder.dart';

class SensorRuntime extends ChangeNotifier {
  SensorRuntime(this.cfg, this.adapt, this.log, this.store) {
    pipeline = Pipeline(cfg, manual);
    recorder = CalibrationRecorder(cfg, store, clock);
    recorder.addListener(notifyListeners);
  }
  final Cfg cfg;
  final AdaptationController adapt;
  final EventLog log;
  final FileStore store;
  final clock = Stopwatch()..start();
  final accel = AccelSource(), light = LightSource();
  final manual = ManualSource();
  late Pipeline pipeline;
  late final CalibrationRecorder recorder;
  PipelineSnapshot? latest;
  Timer? _timer;
  bool active = false;
  void Function(PipelineSnapshot)? onSnapshot;
  void resetInference() {
    pipeline = Pipeline(cfg, manual);
    latest = null;
    adapt.channels = const ChannelState();
    adapt.motion = MotionClass.other;
  }

  Future<void> start() async {
    if (active) return;
    active = true;
    pipeline = Pipeline(cfg, manual);
    await accel.start(cfg, clock, (s) {
      pipeline.add(s);
      recorder.raw(s);
    });
    await light.start();
    _timer = Timer.periodic(
      Duration(milliseconds: (cfg.d('hopSec') * 1000).round()),
      (_) => tick(),
    );
  }

  void tick() {
    final s = pipeline.tick(clock.elapsedMilliseconds, lux: light.lux);
    latest = s;
    adapt.channels = s.smoothed;
    adapt.motion = s.motion;
    adapt.refresh(sensorTick: true);
    recorder.snapshot(s, adapt);
    onSnapshot?.call(s);
    notifyListeners();
  }

  Future<void> stop({bool interrupted = false}) async {
    active = false;
    _timer?.cancel();
    await accel.stop();
    await light.stop();
    if (interrupted) await recorder.stop(interrupted: true);
  }

  Future<void> reconfigure() async {
    final wasActive = active;
    await stop();
    pipeline = Pipeline(cfg, manual);
    if (wasActive) await start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(accel.stop());
    unawaited(light.stop());
    recorder.dispose();
    super.dispose();
  }
}
