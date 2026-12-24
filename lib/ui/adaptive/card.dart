import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';

/// A whole-card target with visible ink above photos and a pressed response.
class AdaptiveCard extends StatefulWidget {
  const AdaptiveCard({
    super.key,
    required this.id,
    required this.label,
    required this.onPressed,
    required this.child,
  });
  final String id, label;
  final VoidCallback onPressed;
  final Widget child;

  @override
  State<AdaptiveCard> createState() => _AdaptiveCardState();
}

class _AdaptiveCardState extends State<AdaptiveCard> {
  bool pressed = false;

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    final colors = Theme.of(context).colorScheme;
    void activate() {
      a.taps.hit(widget.id);
      widget.onPressed();
    }

    return Semantics(
      button: true,
      label: widget.label,
      onTap: activate,
      child: ExcludeSemantics(
        child: AnimatedScale(
          scale: pressed ? .975 : 1,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 100),
          child: Material(
            color: colors.surfaceContainerLowest,
            elevation: pressed ? 0 : 1,
            shadowColor: colors.onSurface.withValues(alpha: .1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: a.tokens.highContrast
                    ? colors.onSurface
                    : colors.outlineVariant,
                width: a.tokens.highContrast ? 2 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                widget.child,
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: ValueKey(widget.id),
                      onHighlightChanged: (value) =>
                          setState(() => pressed = value),
                      onTap: activate,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
