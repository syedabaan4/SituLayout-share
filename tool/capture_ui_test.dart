// Widget renders of generated orders. These are not device or human evidence.
// Run: flutter test tool/capture_ui_test.dart --concurrency=1
import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/app_model.dart';
import 'package:situ_layout/core/types.dart';
import 'package:situ_layout/data/menu.dart';
import 'package:situ_layout/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final config =
        jsonDecode(await File('.dart_tool/package_config.json').readAsString())
            as Map;
    final package = (config['packages'] as List).cast<Map>().firstWhere(
      (p) => p['name'] == 'flutter',
    );
    final root = Directory.fromUri(
      Uri.parse(package['rootUri'] as String),
    ).parent.parent;
    final fonts = '${root.path}/bin/cache/artifacts/material_fonts';
    final text = FontLoader('Roboto');
    for (final weight in ['regular', 'medium', 'bold', 'black']) {
      text.addFont(
        File(
          '$fonts/roboto-$weight.ttf',
        ).readAsBytes().then(ByteData.sublistView),
      );
    }
    await text.load();
    final icons = FontLoader('MaterialIcons');
    icons.addFont(
      File(
        '$fonts/materialicons-regular.otf',
      ).readAsBytes().then(ByteData.sublistView),
    );
    await icons.load();
  });
  for (final compact in [false, true]) {
    for (final mode in LayoutMode.values) {
      for (final page in AppPage.values) {
        final name =
            '${compact ? 'compact' : 'regular'}_${mode.name}_${page.name}';
        testWidgets('render $name', (tester) async {
          tester.view.physicalSize = compact
              ? const Size(360, 640)
              : const Size(412, 915);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = compact
              ? 1.3
              : 1;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            tester.platformDispatcher.clearTextScaleFactorTestValue();
          });
          final a = AppModel();
          a.cart.add(1);
          a.cart.quantity(1, 3);
          a.setNote('Please pack cutlery separately');
          a.adapt.forcedMode = mode;
          a.enter(page);
          a.adapt.noticeVisible = false;
          final key = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(
              key: key,
              child: SituLayoutApp(model: a),
            ),
          );
          await tester.pumpAndSettle();
          final context = tester.element(find.byType(Scaffold).first);
          await tester.runAsync(() async {
            for (final item in menuItems) {
              await precacheImage(AssetImage(item.imageAsset), context);
            }
          });
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          Future<void> save(String suffix) async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            await tester.runAsync(() async {
              final image = await boundary.toImage();
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await Directory('artifacts/ui').create(recursive: true);
              await File(
                'artifacts/ui/$name$suffix.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }

          await save('');
          if (page == AppPage.cart) {
            await tester.ensureVisible(find.text('Delivery'));
            await tester.pumpAndSettle();
            await save('_checkout');
          }
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }
}
