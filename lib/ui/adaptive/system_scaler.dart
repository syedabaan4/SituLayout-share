import 'package:flutter/painting.dart';

/// Multiply the system's (possibly nonlinear) font-size mapping by our token.
class SystemScaler extends TextScaler {
  const SystemScaler(this.system, this.multiplier);
  final TextScaler system;
  final double multiplier;
  @override
  double scale(double fontSize) => system.scale(fontSize) * multiplier;
  @override
  double get textScaleFactor => scale(1);
  @override
  bool operator ==(Object other) =>
      other is SystemScaler &&
      other.system == system &&
      other.multiplier == multiplier;
  @override
  int get hashCode => Object.hash(system, multiplier);
}
