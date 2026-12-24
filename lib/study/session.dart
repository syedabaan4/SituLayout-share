import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../context/adaptation_controller.dart';
import '../context/pipeline.dart';
import '../data/cart_state.dart';
import '../data/menu.dart';
import '../sensing/features.dart';
import '../logging/event_log.dart';
import '../logging/file_store.dart';
import 'design.dart';
import 'task_evaluator.dart';

enum StudyStage { idle, setup, briefing, running, tlx, preference, export }

class StudySession extends ChangeNotifier {
  StudySession(this.cart, this.adapt, this.log, this.store) {
    cart.addListener(observe);
  }
  final CartState cart;
  final AdaptationController adapt;
  final EventLog log;
  final FileStore store;
  StudyStage stage = StudyStage.idle;
  int participant = 1, index = 0, tlxIndex = 0;
  bool pilot = false;
  String notes = '', device = '', eventFile = '', sensorFile = '';
  List<int> tlx = [];
  (bool, bool, bool)? _demoSettings;
  Milestones milestones = Milestones();
  bool get active =>
      eventFile.isNotEmpty &&
      stage != StudyStage.idle &&
      stage != StudyStage.export;
  bool get locked => active;
  Condition get condition => conditionOrder(participant)[index];
  StudyTask get task => taskFor(participant, index);
  Map<String, Object> get metadata => active || stage == StudyStage.export
      ? {
          'participant_id': participant,
          'condition_index': index,
          'interface': condition.interface,
          'context': condition.context,
          'task_set': task.id,
        }
      : {};
  String get scenario =>
      '${condition.context == 'Walking' ? 'Walk at your normal pace along the agreed safe route.' : 'Sit comfortably with the phone in hand.'} '
      'Order 3 x ${itemById(task.target).name}. Add the note \'${task.note}\'. '
      'Make sure delivery is to Home and payment is Cash on Delivery. Then place the order.';
  void setup() {
    stage = StudyStage.setup;
    notifyListeners();
  }

  Future<void> start({
    required int id,
    required bool isPilot,
    required String deviceNote,
    required String researcherNotes,
    bool simulated = false,
  }) async {
    if (store.directory == null || store.error != null) {
      throw StateError(store.error ?? 'Storage unavailable');
    }
    participant = id;
    log.clock
      ..stop()
      ..reset();
    pilot = isPilot;
    device = deviceNote;
    notes = researcherNotes;
    index = 0;
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final prefix = simulated ? 'SIMULATED_' : '';
    eventFile = '${prefix}study_P${id}_$stamp.csv';
    sensorFile = '${prefix}sensors_P${id}_$stamp.csv';
    store.createCsv(
      eventFile,
      eventColumns,
      comment: simulated ? 'SIMULATED test session' : null,
    );
    store.createCsv(
      sensorFile,
      sensorColumns,
      comment: simulated ? 'SIMULATED test session' : null,
    );
    log.onEvent = (row) =>
        store.append(eventFile, eventColumns.map((k) => row[k]));
    stage = StudyStage.briefing;
    _demoSettings = (adapt.enabled, adapt.curation, adapt.enlargement);
    adapt.notificationsSuppressed = true;
    // Establish Full during briefing, before any timed Static task is visible.
    adapt.enabled = false;
    adapt.resetControl();
    log.record(
      'study_start',
      detail: {
        'data_kind': simulated ? 'SIMULATED' : 'REAL_UNVALIDATED',
        'pilot': pilot,
        'device_note': device,
        'notes': notes,
        'order': conditionOrder(id).map((c) => c.code).toList(),
        'cfg': adapt.cfg.values,
        'motion_algorithm': motionAlgorithmVersion,
        'adaptation_notifications': 'suppressed',
      },
    );
    store.textFile(
      '${prefix}metadata_P${id}_$stamp.json',
      jsonEncode({
        'data_kind': simulated ? 'SIMULATED' : 'REAL_UNVALIDATED',
        'pilot': pilot,
        'participant_id': id,
        'device_note': device,
        'notes': notes,
        'cfg': adapt.cfg.values,
        'motion_algorithm': motionAlgorithmVersion,
      }),
    );
    await store.flush();
    if (store.error != null) {
      log.onEvent = null;
      eventFile = '';
      stage = StudyStage.setup;
      _restoreDemo();
      throw StateError(store.error!);
    }
    try {
      await WakelockPlus.enable();
    } catch (_) {
      log.record('wakelock_unavailable');
    }
    notifyListeners();
  }

  void startCondition() {
    if (stage != StudyStage.briefing) return;
    adapt.notificationsSuppressed = true;
    adapt.enabled = condition.interface == 'Adaptive';
    adapt.curation = false;
    adapt.enlargement = true;
    adapt.resetControl();
    stage = StudyStage.running;
    milestones = Milestones();
    log.startTask();
    log.record(
      'condition_start',
      detail: {
        'code': condition.code,
        'pilot': pilot,
        'curation': adapt.curation,
        'enlargement': adapt.enlargement,
        'cfg': adapt.cfg.values,
      },
    );
    log.record(
      'task_start',
      detail: {'target': task.target, 'note': task.note},
    );
    adapt.refresh();
    notifyListeners();
  }

  void observe() {
    if (stage != StudyStage.running) return;
    for (final event in milestones.observe(cart, task)) {
      log.record(event);
    }
  }

  void endTask() {
    if (stage != StudyStage.running) return;
    log.record(
      'task_end',
      detail: {'correct': taskCorrect(cart, task), 'duration_ms': log.elapsed},
    );
    log.clock.stop();
    stage = StudyStage.tlx;
    adapt.enabled = false;
    adapt.resetControl();
    tlx = [];
    tlxIndex = 0;
    notifyListeners();
  }

  void submitTlx(int value) {
    if (stage != StudyStage.tlx || value < 1 || value > 7) return;
    tlx.add(value);
    tlxIndex++;
    if (tlxIndex == 6) {
      log.record(
        'tlx_submitted',
        detail: {for (var i = 0; i < 6; i++) tlxItems[i]: tlx[i]},
      );
      log.record('condition_end');
      if (index == 3) {
        stage = StudyStage.preference;
      } else {
        index++;
        log.clock.reset();
        stage = StudyStage.briefing;
      }
      unawaited(store.flush());
    }
    notifyListeners();
  }

  Future<void> finish(String preference, String comment) async {
    if (stage != StudyStage.preference) return;
    log.record(
      'preference_submitted',
      detail: {'preference': preference, 'comment': comment},
    );
    log.record('study_end');
    stage = StudyStage.export;
    log.onEvent = null;
    _restoreDemo();
    await store.flush();
    try {
      await WakelockPlus.disable();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> abort() async {
    if (!active) return;
    log.record('study_abort', detail: {'stage': stage.name});
    log.clock.stop();
    stage = StudyStage.export;
    log.onEvent = null;
    _restoreDemo();
    await store.flush();
    try {
      await WakelockPlus.disable();
    } catch (_) {}
    notifyListeners();
  }

  void _restoreDemo() {
    adapt.resetControl();
    if (_demoSettings case final settings?) {
      adapt.enabled = settings.$1;
      adapt.curation = settings.$2;
      adapt.enlargement = settings.$3;
    }
    _demoSettings = null;
    adapt.refresh();
    adapt.notificationsSuppressed = false;
  }

  void sensor(PipelineSnapshot s) {
    if (!active) return;
    store.append(sensorFile, [
      DateTime.now().millisecondsSinceEpoch,
      log.elapsed,
      participant,
      index,
      condition.interface,
      condition.context,
      task.id,
      s.motion.name,
      s.features.std,
      s.features.cadence,
      s.lux,
      s.raw.hands.name,
      s.raw.vision.name,
      s.smoothed.hands.name,
      s.smoothed.vision.name,
      adapt.wouldBe.name,
      adapt.mode.name,
    ]);
  }

  @override
  void dispose() {
    cart.removeListener(observe);
    super.dispose();
  }
}
