import 'types.dart';

class Tokens {
  Tokens(
    LayoutMode mode, {
    bool enlargement = true,
    Availability vision = Availability.available,
  }) : minTarget = enlargement ? [48.0, 60.0, 80.0][mode.index] : 48,
       fontScale = enlargement ? [1.0, 1.15, 1.35][mode.index] : 1,
       spacing = enlargement ? [16.0, 20.0, 24.0][mode.index] : 16,
       highContrast = mode == LayoutMode.essential || vision.index >= 2;
  final double minTarget, fontScale, spacing;
  final bool highContrast;
}
