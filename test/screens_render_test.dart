import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/app_model.dart';
import 'package:situ_layout/core/types.dart';
import 'package:situ_layout/main.dart';

void main() {
  for (final size in [const Size(360, 640), const Size(412, 915)]) {
    for (final scale in [1.0, 1.3]) {
      for (final page in AppPage.values) {
        for (final mode in LayoutMode.values) {
          testWidgets(
            '${page.name} ${mode.name} $size font=$scale no overflow',
            (tester) async {
              tester.view.physicalSize = size;
              tester.view.devicePixelRatio = 1;
              tester.platformDispatcher.textScaleFactorTestValue = scale;
              addTearDown(() {
                tester.view.resetPhysicalSize();
                tester.view.resetDevicePixelRatio();
                tester.platformDispatcher.clearTextScaleFactorTestValue();
              });
              final a = AppModel();
              a.cart.add(1);
              a.cart.quantity(1, 3);
              a.setNote('Please ring twice');
              a.adapt.forcedMode = mode;
              a.enter(page);
              await tester.pumpWidget(SituLayoutApp(model: a));
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              if (page == AppPage.cart) {
                expect(
                  find.byType(TextField),
                  mode == LayoutMode.full ? findsNWidgets(2) : findsNothing,
                );
                if (mode != LayoutMode.full) {
                  expect(find.text('No onions'), findsNothing);
                  expect(find.text('Edit instructions'), findsOneWidget);
                  expect(find.text('Note: Please ring twice'), findsOneWidget);
                }
              }
              await tester.pumpWidget(const SizedBox());
            },
          );
        }
      }
    }
  }
  testWidgets('typed note survives mode switch, pointer defers mode change', (
    tester,
  ) async {
    final a = AppModel();
    a.cart.add(1);
    a.enter(AppPage.cart);
    await tester.pumpWidget(SituLayoutApp(model: a));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Keep this note');
    final gesture = await tester.startGesture(const Offset(3, 300));
    a.adapt.forcedMode = LayoutMode.essential;
    a.adapt.refresh();
    await tester.pump(const Duration(seconds: 1));
    expect(a.adapt.mode, LayoutMode.full);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 149));
    expect(a.adapt.mode, LayoutMode.full);
    await tester.pump(const Duration(milliseconds: 5));
    // Controller clock is monotonic real time; timer callback re-checks that clock.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 180)),
    );
    await tester.pumpAndSettle();
    expect(a.adapt.mode, LayoutMode.essential);
    expect(a.cart.note, 'Keep this note');
    expect(find.text('Note: Keep this note'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
