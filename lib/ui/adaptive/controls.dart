import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../app_theme.dart';

class AdaptiveButton extends StatelessWidget {
  const AdaptiveButton({
    super.key,
    required this.id,
    required this.label,
    required this.onPressed,
    this.height,
    this.primary = false,
    this.quiet = false,
    this.pill = false,
    this.child,
    this.icon,
    this.leadingIcon,
  });
  final String id, label;
  final VoidCallback? onPressed;
  final double? height;
  final bool primary;
  final bool quiet, pill;
  final Widget? child;
  final IconData? icon, leadingIcon;
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppModel>();
    final high = app.tokens.highContrast;
    final palette = Theme.of(context).extension<AppPalette>()!;
    final card = child != null;
    final understated = quiet;
    final style = FilledButton.styleFrom(
      minimumSize: Size(app.tokens.minTarget, height ?? app.tokens.minTarget),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      backgroundColor: primary
          ? palette.accent
          : understated
          ? Colors.transparent
          : card
          ? palette.raised
          : palette.control,
      foregroundColor: palette.ink,
      textStyle: Theme.of(context).textTheme.labelLarge,
      elevation: card && !understated && !high ? 1 : 0,
      shadowColor: palette.ink.withValues(alpha: .08),
      surfaceTintColor: Colors.transparent,
      side: BorderSide(
        color: high && !understated
            ? palette.ink
            : primary || understated || (!pill && !card)
            ? Colors.transparent
            : palette.rule,
        width: high ? 2 : 1,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          pill
              ? 24
              : card
              ? 20
              : 16,
        ),
      ),
    );
    return FilledButton(
      key: ValueKey(id),
      style: style,
      onPressed: onPressed == null
          ? null
          : () {
              app.taps.hit(id);
              onPressed!();
            },
      child:
          child ??
          (icon == null
              ? leadingIcon == null
                    ? Text(label, textAlign: TextAlign.center)
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(leadingIcon, size: 20),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(label, textAlign: TextAlign.center),
                          ),
                        ],
                      )
              : Icon(icon, size: 24)),
    );
  }
}

class AdaptiveChip extends StatelessWidget {
  const AdaptiveChip({
    super.key,
    required this.id,
    required this.label,
    required this.onPressed,
    this.selected = false,
  });
  final String id, label;
  final VoidCallback onPressed;
  final bool selected;
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: AdaptiveButton(
      id: id,
      label: label,
      leadingIcon: selected ? Icons.check_rounded : null,
      onPressed: onPressed,
      primary: selected,
      pill: true,
    ),
  );
}

class AdaptiveStepperButton extends StatelessWidget {
  const AdaptiveStepperButton({
    super.key,
    required this.id,
    required this.label,
    required this.onPressed,
    this.semanticLabel,
    this.icon,
  });
  final String id, label;
  final VoidCallback onPressed;
  final String? semanticLabel;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel ?? label,
    excludeSemantics: true,
    button: true,
    onTap: () {
      context.read<AppModel>().taps.hit(id);
      onPressed();
    },
    child: AdaptiveButton(
      id: id,
      label: label,
      onPressed: onPressed,
      icon: icon,
    ),
  );
}

class AdaptiveListTile extends StatelessWidget {
  const AdaptiveListTile({
    super.key,
    required this.id,
    required this.label,
    required this.onPressed,
    this.height,
    this.child,
  });
  final String id, label;
  final VoidCallback onPressed;
  final double? height;
  final Widget? child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SizedBox(
      width: double.infinity,
      child: AdaptiveButton(
        id: id,
        label: label,
        height: height,
        onPressed: onPressed,
        child: child,
      ),
    ),
  );
}

Future<T?> adaptiveSelect<T>(
  BuildContext context,
  String id,
  String title,
  Map<T, String> choices,
) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              for (final e in choices.entries)
                AdaptiveListTile(
                  id: '$id.${e.key}',
                  label: e.value,
                  onPressed: () => Navigator.pop(ctx, e.key),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
