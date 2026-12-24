import 'dart:async';
import 'package:light/light.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../core/config.dart';
import 'features.dart';

class AccelSource {
  StreamSubscription<UserAccelerometerEvent>? _sub;
  bool isAvailable = false;
  Future<void> start(
    Cfg cfg,
    Stopwatch clock,
    void Function(AccelSample) onSample,
  ) async {
    await stop();
    try {
      _sub =
          userAccelerometerEventStream(
            samplingPeriod: cfg.ms('sensorPeriodMs'),
          ).listen(
            (e) {
              isAvailable = true;
              onSample(AccelSample(clock.elapsedMilliseconds, e.x, e.y, e.z));
            },
            onError: (Object error) {
              isAvailable = false;
            },
            cancelOnError: true,
          );
    } catch (_) {
      isAvailable = false;
    }
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    isAvailable = false;
  }
}

class LightSource {
  StreamSubscription<int>? _sub;
  bool isAvailable = false;
  double? lux;
  Future<void> start() async {
    await stop();
    try {
      _sub = Light().lightSensorStream.listen(
        (value) {
          isAvailable = value >= 0;
          lux = isAvailable ? value.toDouble() : null;
        },
        onError: (Object error) {
          isAvailable = false;
          lux = null;
        },
        onDone: () {
          isAvailable = false;
          lux = null;
        },
        cancelOnError: true,
      );
    } catch (_) {
      isAvailable = false;
      lux = null;
    }
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    isAvailable = false;
    lux = null;
  }
}
