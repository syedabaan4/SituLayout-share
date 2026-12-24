import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/app_model.dart';
import 'package:situ_layout/core/types.dart';
import 'package:situ_layout/main.dart';
import 'package:situ_layout/study/session.dart';
import 'package:situ_layout/ui/screens/menu_screen.dart';

void main() {
  test('forced > pin > static > auto; static computes would-be', () {
    final a = AppModel();
    a.adapt.channels = const ChannelState(hands: Availability.affected);
    a.adapt.enabled = false;
    a.adapt.refresh(sensorTick: true);
    expect(a.adapt.mode, LayoutMode.full);
    expect(a.adapt.wouldBe, LayoutMode.reduced);
    expect(a.log.rows.any((r) => r['event'] == 'mode_would_be'), true);
    a.adapt.enabled = true;
    a.adapt.pinFull('chip_pin_full');
    expect(a.adapt.mode, LayoutMode.full);
    a.adapt.forcedMode = LayoutMode.essential;
    a.adapt.refresh();
    expect(a.adapt.mode, LayoutMode.essential);
    a.dispose();
  });
  test(
    'hidden filters cannot prevent Essential access; curation is independent',
    () {
      final a = AppModel();
      a.search = 'no matching food';
      a.category = 'Desserts';
      a.showAll = true;
      a.adapt.forcedMode = LayoutMode.essential;
      a.adapt.refresh();
      expect(visibleItems(a).length, 12);
      a.showAll = false;
      expect(a.adapt.curation, false);
      expect(visibleItems(a).length, 12);
      a.adapt.curation = true;
      expect(visibleItems(a).map((i) => i.id), [1, 3]);
      a.adapt.curation = false;
      expect(visibleItems(a).length, 12);
      a.dispose();
    },
  );
  testWidgets('enlargement off restores keyboard independently of curation', (
    tester,
  ) async {
    final a = AppModel();
    a.cart.add(1);
    a.adapt.enlargement = false;
    a.adapt.curation = true;
    a.adapt.forcedMode = LayoutMode.essential;
    a.enter(AppPage.cart);
    await tester.pumpWidget(SituLayoutApp(model: a));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
    expect(a.tokens.minTarget, 48);
    expect(a.adapt.curation, true);
    await tester.pumpWidget(const SizedBox());
  });
  for (final page in AppPage.values) {
    for (final mode in LayoutMode.values) {
      testWidgets('running study $page $mode 360x640 font 1.3', (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });
        final a = AppModel();
        a.study.eventFile = 'SIMULATED';
        a.study.stage = StudyStage.running;
        a.cart.add(1);
        a.adapt.forcedMode = mode;
        a.enter(page);
        await tester.pumpWidget(SituLayoutApp(model: a));
        await tester.pumpAndSettle();
        expect(find.text('ⓘ Task instructions'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
