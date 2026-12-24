import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../core/config.dart';
import '../context/pipeline.dart';
import '../context/adaptation_controller.dart';
import '../logging/file_store.dart';
import 'features.dart';

class CalibrationRecorder extends ChangeNotifier {
  CalibrationRecorder(this.cfg, this.store, this.clock);
  final Cfg cfg;
  final FileStore store;
  final Stopwatch clock;
  bool active = false;
  bool _synthetic = false;
  String label = 'still_seated',
      participant = '1',
      hold = 'one_hand',
      device = '';
  String? _raw, _features, _meta;
  int _start = 0, _onset = 0, _index = 0, _duration = 30, _epoch = 0;
  List<String> _protocol = [];
  Timer? _timer;
  int get remaining => active
      ? ((_onset + _duration * 1000 - clock.elapsedMilliseconds) / 1000)
            .ceil()
            .clamp(0, _duration)
      : 0;
  Future<void> start({
    required String participantId,
    required String deviceNote,
    required String holdStyle,
    required String selectedLabel,
    required int duration,
    bool protocol = false,
    bool synthetic = false,
  }) async {
    if (active) throw StateError('Already recording');
    if (store.directory == null || store.error != null) {
      throw StateError(store.error ?? 'Storage not initialized');
    }
    participant = participantId;
    device = deviceNote;
    hold = holdStyle;
    _duration = duration;
    _index = 0;
    _protocol = protocol
        ? [
            'still_seated',
            'walking_hand',
            'still_seated',
            'running',
            'still_seated',
          ]
        : [selectedLabel];
    label = _protocol.first;
    _start = clock.elapsedMilliseconds;
    _onset = _start;
    _epoch = DateTime.now().millisecondsSinceEpoch;
    _synthetic = synthetic;
    final prefix =
        '${synthetic ? 'SYNTHETIC_' : ''}calibration_P${participant}_${DateTime.now().microsecondsSinceEpoch}';
    _raw = '${prefix}_raw.csv';
    _features = '${prefix}_features.csv';
    _meta = '${prefix}_metadata.json';
    store.createCsv(_raw!, [
      'ts_ms',
      't_ms',
      'participant_id',
      'device_note',
      'hold_style',
      'label',
      'label_onset_ms',
      'x',
      'y',
      'z',
    ], comment: synthetic ? 'SYNTHETIC test recording' : null);
    store.createCsv(_features!, [
      'ts_ms',
      't_ms',
      'participant_id',
      'device_note',
      'hold_style',
      'label',
      'label_onset_ms',
      'std',
      'cadence',
      'peaks',
      'samples',
      'valid',
      'motion_class',
      'lux',
      'raw_hands',
      'raw_vision',
      'hands',
      'vision',
      'would_be_mode',
      'applied_mode',
      'motion_algorithm',
    ], comment: synthetic ? 'SYNTHETIC test recording' : null);
    active = true;
    _schedule();
    notifyListeners();
    await store.flush();
    if (store.error != null) {
      final failure = store.error!;
      await stop(interrupted: true);
      throw StateError(failure);
    }
    try {
      await WakelockPlus.enable();
    } catch (_) {
      /* Recordings still work; verify device timeout. */
    }
  }

  void _schedule() {
    _timer = Timer(Duration(seconds: _duration), () {
      _index++;
      if (_index >= _protocol.length) {
        stop();
        return;
      }
      _onset = clock.elapsedMilliseconds;
      label = _protocol[_index];
      _schedule();
      notifyListeners();
    });
  }

  List<Object?> _prefix(int ms) => [
    _epoch + ms - _start,
    ms - _start,
    participant,
    device,
    hold,
    label,
    _onset - _start,
  ];
  void raw(AccelSample s) {
    if (active) store.append(_raw!, [..._prefix(s.ms), s.x, s.y, s.z]);
  }

  void snapshot(PipelineSnapshot s, AdaptationController a) {
    if (!active) return;
    store.append(_features!, [
      ..._prefix(s.timestampMs),
      s.features.std,
      s.features.cadence,
      s.features.peaks,
      s.features.samples,
      s.features.valid,
      s.motion.name,
      s.lux,
      s.raw.hands.name,
      s.raw.vision.name,
      s.smoothed.hands.name,
      s.smoothed.vision.name,
      a.wouldBe.name,
      a.mode.name,
      motionAlgorithmVersion,
    ]);
    notifyListeners();
  }

  Future<void> stop({bool interrupted = false}) async {
    if (!active) return;
    active = false;
    _timer?.cancel();
    store.textFile(
      _meta!,
      jsonEncode({
        'kind': _synthetic ? 'SYNTHETIC' : 'REAL_RECORDING_UNVALIDATED',
        'participant_id': participant,
        'device_note': device,
        'hold_style': hold,
        'protocol': _protocol,
        'segment_duration_s': _duration,
        'interrupted': interrupted,
        'cfg': cfg.values,
        'motion_algorithm': motionAlgorithmVersion,
        'start_ts_ms': _epoch,
      }),
    );
    notifyListeners();
    await store.flush();
    try {
      await WakelockPlus.disable();
    } catch (_) {
      /* May be unsupported in tests. */
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
