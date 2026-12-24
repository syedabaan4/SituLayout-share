import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../app_theme.dart';

/// Shared surface for order details, checkout sections and confirmation.
class SurfaceSection extends StatelessWidget {
  const SurfaceSection({super.key, required this.child, this.padding = 16});
  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final high = context.watch<AppModel>().tokens.highContrast;
    final palette = Theme.of(context).extension<AppPalette>()!;
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: palette.raised,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.rule, width: high ? 2 : 1),
      ),
      child: child,
    );
  }
}
