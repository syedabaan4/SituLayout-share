import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:light/light.dart';
import 'package:situ_layout/sensing/sources.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'missing Android light sensor degrades to unavailable without crashing',
    () async {
      Light.debugIsAndroidOverride = true;
      const channel = MethodChannel('light.eventChannel');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'listen') {
              throw PlatformException(code: 'NO_SENSOR');
            }
            return null;
          });
      final source = LightSource();
      await source.start();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(source.isAvailable, false);
      expect(source.lux, isNull);
      await source.stop();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      Light.debugReset();
    },
  );
}
