import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/app_model.dart';
import 'package:situ_layout/core/types.dart';
import 'package:situ_layout/main.dart';
import 'package:situ_layout/ui/adaptive/card.dart';
import 'package:situ_layout/ui/screens/menu_photo.dart';

void main() {
  testWidgets(
    'photo card responds to press, opens detail and only Add changes cart',
    (tester) async {
      final a = AppModel();
      await tester.pumpWidget(SituLayoutApp(model: a));
      await tester.pumpAndSettle();
      // A pointer-release timer can begin a mode cross-fade during this pump.
      await tester.pump(a.cfg.ms('touchLockReleaseMs'));
      await tester.pumpAndSettle();
      final card = find.byKey(const ValueKey('menu.card.1'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(tester.getCenter(card));
      await tester.pump(const Duration(milliseconds: 150));
      final scale = tester.widget<AnimatedScale>(
        find.descendant(
          of: find.byType(AdaptiveCard).first,
          matching: find.byType(AnimatedScale),
        ),
      );
      expect(scale.scale, lessThan(1));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(a.page, AppPage.item);
      expect(a.cart.count, 0);
      final photo = tester.widget<MenuPhoto>(find.byType(MenuPhoto));
      expect(photo.item.id, 1);
      expect(photo.height, greaterThanOrEqualTo(180));
      await tester.tap(find.byKey(const ValueKey('item.add')));
      await tester.pumpAndSettle();
      expect(a.cart.lines, {1: 1});
      expect(a.page, AppPage.menu);
      expect(
        a.log.rows.where(
          (row) => row['target_id'] == 'menu.card.1' && row['event'] == 'hit',
        ),
        hasLength(1),
      );
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final mode in [LayoutMode.reduced, LayoutMode.essential]) {
    testWidgets(
      '$mode custom instructions work with keyboard and survive adaptation and dismissal',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
          tester.view.resetViewInsets();
        });
        final a = AppModel();
        a.cart.add(1);
        a.adapt.forcedMode = mode;
        a.enter(AppPage.cart);
        await tester.pumpWidget(SituLayoutApp(model: a));
        await tester.pumpAndSettle();
        // A pointer-release timer can begin a mode cross-fade during this pump.
        await tester.pump(a.cfg.ms('touchLockReleaseMs'));
        await tester.pumpAndSettle();
        expect(find.text('No onions'), findsNothing);
        expect(find.text('Extra sauce'), findsNothing);
        expect(find.text('Leave at door'), findsNothing);
        final edit = find.byKey(const ValueKey('cart.note.edit'));
        await tester.ensureVisible(edit);
        await tester.pumpAndSettle();
        await tester.tap(edit);
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pumpAndSettle();
        final field = find.byKey(const ValueKey('cart.instructions.field'));
        await tester.enterText(field, 'Pack cutlery separately');
        expect(a.cart.note, 'Pack cutlery separately');
        expect(tester.takeException(), isNull);
        // Editing remains usable when the underlying page changes mode.
        a.adapt.forcedMode = LayoutMode.full;
        a.adapt.refresh();
        await tester.pumpAndSettle();
        await tester.enterText(field.last, 'Pack cutlery separately, please');
        final done = find.byKey(const ValueKey('cart.note.done'));
        expect(done.hitTestable(), findsOneWidget);
        expect(tester.getBottomRight(done).dy, lessThanOrEqualTo(360));
        await tester.pumpAndSettle();
        await tester.tap(done);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(a.cart.note, 'Pack cutlery separately, please');
        expect(a.noteController.text, a.cart.note);
        a.adapt.forcedMode = mode;
        a.adapt.refresh();
        await tester.pumpAndSettle();
        // A pointer-release timer can begin a mode cross-fade during this pump.
        await tester.pump(a.cfg.ms('touchLockReleaseMs'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(edit);
        await tester.pumpAndSettle();
        await tester.tap(edit);
        await tester.pumpAndSettle();
        await tester.enterText(field, 'Updated without pressing Done');
        Navigator.of(tester.element(field)).pop();
        await tester.pumpAndSettle();
        expect(a.cart.note, 'Updated without pressing Done');
        expect(
          find.text('Note: Updated without pressing Done'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
