import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/app_model.dart';
import 'package:situ_layout/core/types.dart';
import 'package:situ_layout/data/menu.dart';
import 'package:situ_layout/main.dart';

void main() {
  void smallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }

  for (final mode in LayoutMode.values) {
    testWidgets(
      '$mode add feedback leaves cart accessible and delete removes last item',
      (tester) async {
        smallScreen(tester);
        final a = AppModel();
        a.adapt.forcedMode = mode;
        a.openItem(menuItems.first);
        await tester.pumpWidget(SituLayoutApp(model: a));
        await tester.pumpAndSettle();
        await tester.pump(a.cfg.ms('bannerMs'));
        await tester.tap(find.byKey(const ValueKey('item.add')));
        // Check while the feedback is visible, before its timeout.
        await tester.pump(const Duration(milliseconds: 400));
        final cart = find.byKey(const ValueKey('menu.cart'));
        final snack = find.byType(SnackBar);
        expect(snack, findsOneWidget);
        expect(
          tester.getBottomRight(snack).dy,
          lessThanOrEqualTo(tester.getTopLeft(cart).dy),
        );
        expect(cart.hitTestable(), findsOneWidget);
        await tester.tap(cart);
        await tester.pumpAndSettle();
        expect(a.page, AppPage.cart);
        final remove = find.byKey(const ValueKey('cart.qty.minus.1'));
        await tester.ensureVisible(remove);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: remove,
            matching: find.byIcon(Icons.delete_outline),
          ),
          findsOneWidget,
        );
        await tester.tap(remove);
        await tester.pumpAndSettle();
        expect(a.cart.lines, isEmpty);
        expect(
          a.log.rows.any(
            (row) =>
                row['event'] == 'hit' && row['target_id'] == 'cart.qty.minus.1',
          ),
          true,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  for (final mode in [LayoutMode.reduced, LayoutMode.essential]) {
    testWidgets(
      '$mode direct delivery and payment choices are independent and sized',
      (tester) async {
        smallScreen(tester);
        final a = AppModel();
        a.cart.add(1);
        a.adapt.forcedMode = mode;
        a.enter(AppPage.cart);
        await tester.pumpWidget(SituLayoutApp(model: a));
        await tester.pumpAndSettle();
        await tester.pump(a.cfg.ms('bannerMs'));
        expect(find.byKey(const ValueKey('cart.change')), findsNothing);
        Future<void> choose(String id) async {
          final button = find.byKey(ValueKey(id));
          await tester.ensureVisible(button);
          await tester.pumpAndSettle();
          expect(
            tester.getSize(button).height,
            greaterThanOrEqualTo(mode == LayoutMode.essential ? 80 : 60),
          );
          await tester.tap(button);
          await tester.pumpAndSettle();
        }

        await choose('cart.address.Office');
        expect(a.cart.address, 'Office');
        expect(a.cart.payment, 'Cash on Delivery');
        await choose('cart.address.Office');
        expect(a.cart.address, 'Office');
        await choose('cart.payment.Card');
        expect(a.cart.payment, 'Card');
        expect(a.cart.address, 'Office');
        await choose('cart.address.Home');
        expect(a.cart.address, 'Home');
        expect(a.cart.payment, 'Card');
        await choose('cart.payment.Cash on Delivery');
        await choose('cart.payment.Cash on Delivery');
        expect(a.cart.payment, 'Cash on Delivery');
        expect(a.cart.address, 'Home');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
