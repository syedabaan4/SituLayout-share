import 'dart:async';
import 'package:flutter/material.dart';
import '../core/config.dart';
import '../core/types.dart';
import '../logging/event_log.dart';

class AdaptationController extends ChangeNotifier {
  AdaptationController(this.cfg, this.log);
  final Cfg cfg;
  final EventLog log;
  LayoutMode mode = LayoutMode.full;
  LayoutMode? forcedMode, pendingMode;
  ChannelState channels = const ChannelState();
  TaskDemand demand = TaskDemand.menu;
  MotionClass motion = MotionClass.still;
  bool enabled = true, curation = false, enlargement = true;
  final Set<int> _pointers = {};
  final Stopwatch _clock = Stopwatch()..start();
  int _lastUp = -100000, _pinUntil = 0;
  Timer? _release, _pin, _notice;
  bool noticeVisible = false;
  bool _notificationsSuppressed = false;
  bool get notificationsSuppressed => _notificationsSuppressed;
  set notificationsSuppressed(bool value) {
    _notificationsSuppressed = value;
    if (value) _clearNotice();
    notifyListeners();
  }

  void _clearNotice() {
    noticeVisible = false;
    _notice?.cancel();
  }

  bool _appliedOnce = false;
  LayoutMode? _lastWould;
  int get pinRemaining =>
      ((_pinUntil - _clock.elapsedMilliseconds) / 1000).ceil().clamp(0, 9999);
  LayoutMode get wouldBe => decideMode(channels, demand);
  String get reason =>
      'hands=${channels.hands.name}(${motion.name}), '
      'vision=${channels.vision.name}, demand=$demand';
  String get plainReason => motion == MotionClass.walking
      ? 'walking detected'
      : motion == MotionClass.running
      ? 'strong motion detected'
      : channels.vision.index >= 2
      ? 'visibility is limited'
      : channels.hands.index >= 2
      ? 'hands are constrained'
      : 'interaction is available';
  void pointerDown(int id) {
    _pointers.add(id);
    _release?.cancel();
  }

  void pointerUp(int id) {
    _pointers.remove(id);
    _lastUp = _clock.elapsedMilliseconds;
    refresh();
  }

  void pinFull(String event) {
    if (notificationsSuppressed) return;
    log.record(event);
    _pinUntil = _clock.elapsedMilliseconds + cfg.i('pinFullSeconds') * 1000;
    _pin?.cancel();
    _pin = Timer(Duration(seconds: cfg.i('pinFullSeconds')), refresh);
    refresh();
  }

  void resetControl() {
    forcedMode = null;
    _pinUntil = 0;
    _pin?.cancel();
    _clearNotice();
    refresh();
  }

  void refresh({bool sensorTick = false, bool releaseReady = false}) {
    if (!enabled || notificationsSuppressed) _clearNotice();
    final automatic = wouldBe;
    if (!enabled && (sensorTick || _lastWould != automatic)) {
      log.record(
        'mode_would_be',
        detail: {'mode': automatic.name, 'reason': reason},
      );
    }
    _lastWould = automatic;
    final target =
        forcedMode ??
        (pinRemaining > 0
            ? LayoutMode.full
            : !enabled
            ? LayoutMode.full
            : automatic);
    if (target == mode) {
      pendingMode = null;
      notifyListeners();
      return;
    }
    if (pendingMode != target) {
      pendingMode = target;
      log.record(
        'mode_pending',
        detail: {'mode': target.name, 'reason': reason},
      );
    }
    _release?.cancel();
    if (_pointers.isEmpty) {
      final left =
          cfg.i('touchLockReleaseMs') - (_clock.elapsedMilliseconds - _lastUp);
      if (left > 0 && !releaseReady) {
        _release = Timer(
          Duration(milliseconds: left),
          () => refresh(releaseReady: true),
        );
      } else {
        if (target == LayoutMode.essential) {
          FocusManager.instance.primaryFocus?.unfocus();
        }
        mode = target;
        pendingMode = null;
        log.record(
          'mode_change',
          detail: {'mode': mode.name, 'reason': reason},
        );
        if (_appliedOnce && enabled && !notificationsSuppressed) {
          noticeVisible = true;
          log.record('mode_indicator_highlight', detail: plainReason);
          _notice?.cancel();
          // Retain the persisted duration key for compatibility with old Cfg.
          _notice = Timer(cfg.ms('bannerMs'), () {
            noticeVisible = false;
            notifyListeners();
          });
        }
        _appliedOnce = true;
      }
    }
    notifyListeners();
  }

  void initialize() {
    _appliedOnce = true;
  }

  @override
  void dispose() {
    _release?.cancel();
    _pin?.cancel();
    _notice?.cancel();
    super.dispose();
  }
}
