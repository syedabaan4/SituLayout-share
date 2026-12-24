import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/app_model.dart';
import 'package:situ_layout/context/pipeline.dart';
import 'package:situ_layout/core/types.dart';
import 'package:situ_layout/study/session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'complete four-condition instrument writes study, sensors, TLX and preference',
    () async {
      final dir = await Directory.systemTemp.createTemp(
            'situ_SIMULATED_study_test',
          ),
          a = AppModel();
      await a.store.init(dir);
      a.adapt.curation = true;
      a.adapt.enlargement = false;
      a.adapt.forcedMode = LayoutMode.essential;
      a.adapt.refresh();
      expect(a.adapt.noticeVisible, true);
      await a.study.start(
        simulated: true,
        id: 999,
        isPilot: true,
        deviceNote: 'SIMULATED UNIT TEST',
        researcherNotes: 'SIMULATED',
      );
      expect(a.adapt.noticeVisible, false);
      expect(a.adapt.notificationsSuppressed, true);
      for (var index = 0; index < 4; index++) {
        expect(a.study.stage, StudyStage.briefing);
        a.sensors.manual.ignoreSensors = true;
        a.sensors.manual.hands = Availability.unavailable;
        a.beginCondition();
        expect(a.sensors.manual.ignoreSensors, false);
        expect(a.sensors.manual.hands, Availability.available);
        expect(a.adapt.curation, false);
        expect(a.adapt.enlargement, true);
        expect(a.adapt.forcedMode, isNull);
        a.adapt.channels = const ChannelState(hands: Availability.affected);
        a.adapt.refresh(sensorTick: true);
        expect(
          a.adapt.mode,
          a.study.condition.interface == 'Static'
              ? LayoutMode.full
              : LayoutMode.reduced,
        );
        expect(a.adapt.noticeVisible, false);
        final task = a.study.task;
        a.openItem(a.selected);
        a.cart.add(task.target);
        a.cart.quantity(task.target, 3);
        a.setNote(task.note);
        a.study.sensor(Pipeline(a.cfg, ManualSource()).tick(3000));
        a.placeOrder();
        a.done();
        expect(a.study.stage, StudyStage.tlx);
        for (var item = 0; item < 6; item++) {
          a.study.submitTlx(4);
        }
      }
      expect(a.study.stage, StudyStage.preference);
      await a.study.finish('No preference', 'SIMULATED');
      expect(a.study.stage, StudyStage.export);
      expect(a.adapt.notificationsSuppressed, false);
      expect(a.adapt.curation, true);
      expect(a.adapt.enlargement, false);
      final files = await a.store.files(),
          events = await files
              .firstWhere((f) => f.path.contains('study_P'))
              .readAsString();
      expect('"task_end"'.allMatches(events).length, 4);
      expect('"tlx_submitted"'.allMatches(events).length, 4);
      expect(events, contains('"study_end"'));
      expect(events, contains('"mode_change"'));
      expect(events, contains('"mode_would_be"'));
      expect(events, isNot(contains('"banner_shown"')));
      expect(events, isNot(contains('"mode_indicator_highlight"')));
      expect(events, contains('"pilot"" : true'.replaceAll(' ', '')));
      final sensor = files.firstWhere((f) => f.path.contains('sensors_P'));
      expect(await a.store.count(sensor), 4);
      a.dispose();
      await dir.delete(recursive: true);
    },
  );
  test(
    'aborting suppresses existing notices and restores demo settings',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'situ_SIMULATED_abort_test',
      );
      final a = AppModel();
      await a.store.init(dir);
      await a.study.start(
        id: 998,
        isPilot: true,
        deviceNote: 'SIMULATED',
        researcherNotes: '',
        simulated: true,
      );
      a.beginCondition();
      a.adapt.channels = const ChannelState(hands: Availability.affected);
      a.adapt.refresh();
      expect(a.adapt.noticeVisible, false);
      await a.study.abort();
      expect(a.adapt.enabled, true);
      expect(a.adapt.notificationsSuppressed, false);
      expect(a.adapt.noticeVisible, false);
      a.enter(AppPage.cart);
      expect(a.adapt.mode, LayoutMode.essential);
      expect(a.adapt.noticeVisible, true);
      a.dispose();
      await dir.delete(recursive: true);
    },
  );
}
