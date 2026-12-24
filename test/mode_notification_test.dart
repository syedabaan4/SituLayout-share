import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/app_model.dart';
import 'package:situ_layout/core/types.dart';
import 'package:situ_layout/main.dart';
import 'package:situ_layout/study/session.dart';

void main() {
  testWidgets(
    'indicator highlight keeps its bounds and normal explanation/pin works',
    (tester) async {
      final a = AppModel();
      await tester.pumpWidget(SituLayoutApp(model: a));
      await tester.pumpAndSettle();
      final indicator = find.byKey(const ValueKey('mode.indicator'));
      final bounds = tester.getRect(indicator);
      a.adapt.noticeVisible = true;
      a.changed();
      await tester.pumpAndSettle();
      expect(tester.getRect(indicator), bounds);
      expect(find.byType(SnackBar), findsNothing);
      await tester.tap(find.byKey(const ValueKey('mode.chip')));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Why this view?'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('mode.pin')));
      await tester.pumpAndSettle();
      expect(a.adapt.pinRemaining, greaterThan(0));
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'study adapts and logs without highlight, banner, toast or explanation popup',
    (tester) async {
      final a = AppModel();
      a.study.eventFile = 'SIMULATED_TEST';
      a.study.stage = StudyStage.running;
      a.adapt.notificationsSuppressed = true;
      await tester.pumpWidget(SituLayoutApp(model: a));
      a.adapt.channels = const ChannelState(hands: Availability.affected);
      a.adapt.refresh(sensorTick: true);
      await tester.pumpAndSettle();
      expect(a.adapt.mode, LayoutMode.reduced);
      expect(a.adapt.noticeVisible, false);
      expect(a.log.rows.any((r) => r['event'] == 'mode_change'), true);
      expect(
        a.log.rows.any(
          (r) =>
              r['event'] == 'banner_shown' ||
              r['event'] == 'mode_indicator_highlight',
        ),
        false,
      );
      final indicator = tester.widget<AnimatedContainer>(
        find.byKey(const ValueKey('mode.indicator')),
      );
      expect(indicator.duration, Duration.zero);
      expect(find.text('Simplified'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await tester.tap(find.byKey(const ValueKey('mode.chip')));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      a.enter(AppPage.cart);
      await tester.pumpAndSettle();
      expect(a.adapt.mode, LayoutMode.essential);
      expect(a.adapt.noticeVisible, false);
      await tester.pumpWidget(const SizedBox());
    },
  );

  test('all manual modes and Auto still respond independently of notices', () {
    final a = AppModel();
    a.adapt.channels = const ChannelState(hands: Availability.affected);
    for (final mode in LayoutMode.values) {
      a.adapt.forcedMode = mode;
      a.adapt.refresh();
      expect(a.adapt.mode, mode);
    }
    a.adapt.forcedMode = null;
    a.adapt.refresh();
    expect(a.adapt.mode, LayoutMode.reduced);
    expect(a.adapt.noticeVisible, true);
    a.adapt.notificationsSuppressed = true;
    expect(a.adapt.noticeVisible, false);
    a.enter(AppPage.cart);
    expect(a.adapt.mode, LayoutMode.essential);
    a.adapt.notificationsSuppressed = false;
    expect(a.adapt.noticeVisible, false); // Never replay a stale study notice.
    a.enter(AppPage.menu);
    expect(a.adapt.noticeVisible, true);
    a.dispose();
  });
}
