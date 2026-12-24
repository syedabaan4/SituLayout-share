import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/ui/app_theme.dart';

double contrast(double a, double b) => (max(a, b) + .05) / (min(a, b) + .05);

void main() {
  test(
    'Golden Hour keeps readable foregrounds in normal and high contrast views',
    () {
      for (final high in [false, true]) {
        final theme = AppTheme.light(highContrast: high);
        final p = theme.extension<AppPalette>()!;
        expect(
          contrast(p.ink.computeLuminance(), p.accent.computeLuminance()),
          greaterThanOrEqualTo(7),
        );
        expect(
          contrast(p.ink.computeLuminance(), p.control.computeLuminance()),
          greaterThanOrEqualTo(7),
        );
        expect(
          contrast(
            p.secondaryInk.computeLuminance(),
            p.raised.computeLuminance(),
          ),
          greaterThanOrEqualTo(high ? 7 : 4.5),
        );
        expect(
          contrast(p.ink.computeLuminance(), p.ground.computeLuminance()),
          greaterThanOrEqualTo(7),
        );
      }
    },
  );
}
