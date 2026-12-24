import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../researcher_panel.dart';
import '../app_theme.dart';
import 'controls.dart';

const modeLabels = ['Standard', 'Simplified', 'Essential'];

class ScreenHeader extends StatefulWidget {
  const ScreenHeader({super.key});
  @override
  State<ScreenHeader> createState() => _ScreenHeaderState();
}

class _ScreenHeaderState extends State<ScreenHeader> {
  final List<int> taps = [];
  final Stopwatch clock = Stopwatch()..start();
  Timer? hold;
  bool held = false;
  @override
  void dispose() {
    hold?.cancel();
    super.dispose();
  }

  Future<void> why() async {
    final a = context.read<AppModel>(), now = clock.elapsedMilliseconds;
    taps.removeWhere((t) => now - t > 2000);
    taps.add(now);
    if (taps.length >= 5) {
      taps.clear();
      await openResearcher(context);
      return;
    }
    // Reserve the full gesture window before opening a one-tap explanation.
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted || taps.isEmpty || taps.last != now || a.study.active) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Why this view?',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              Text(a.adapt.plainReason),
              const SizedBox(height: 16),
              AdaptiveButton(
                id: 'mode.pin',
                label:
                    'Switch to standard view for ${a.cfg.i('pinFullSeconds')} s',
                onPressed: () {
                  a.adapt.pinFull('chip_pin_full');
                  Navigator.pop(ctx);
                },
              ),
              AdaptiveButton(
                id: 'mode.close',
                label: 'Close',
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    final back = a.page == AppPage.item || a.page == AppPage.cart;
    final palette = Theme.of(context).extension<AppPalette>()!;
    final highlight =
        a.adapt.noticeVisible &&
        !a.study.active &&
        !a.adapt.notificationsSuppressed;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Listener(
                  onPointerDown: (_) {
                    held = false;
                    hold = Timer(const Duration(seconds: 2), () {
                      if (mounted) {
                        held = true;
                        openResearcher(context);
                      }
                    });
                  },
                  onPointerUp: (_) => hold?.cancel(),
                  onPointerCancel: (_) => hold?.cancel(),
                  child: AdaptiveButton(
                    id: back ? 'nav.back' : 'app.title',
                    label: back ? 'Back to menu' : 'SituLayout',
                    quiet: true,
                    leadingIcon: back ? Icons.arrow_back_rounded : null,
                    onPressed: () {
                      if (back && !held) a.enter(AppPage.menu);
                    },
                    child: back
                        ? null
                        : Text(
                            'SituLayout',
                            maxLines: 1,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                  ),
                ),
              ),
              if (a.adapt.enabled) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: AnimatedContainer(
                    key: const ValueKey('mode.indicator'),
                    duration:
                        a.study.active ||
                            a.adapt.notificationsSuppressed ||
                            MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : a.cfg.ms('layoutAnimMs'),
                    decoration: BoxDecoration(
                      color: highlight ? palette.accent : palette.control,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: highlight || a.tokens.highContrast
                            ? palette.ink
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: AdaptiveButton(
                      id: 'mode.chip',
                      label: modeLabels[a.adapt.mode.index],
                      quiet: true,
                      pill: true,
                      onPressed: why,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (a.study.active)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: AdaptiveButton(
                id: 'study.info',
                label: 'ⓘ Task instructions',
                onPressed: () {
                  a.log.record('instruction_viewed');
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (ctx) => SafeArea(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(a.study.scenario),
                            AdaptiveButton(
                              id: 'study.info.close',
                              label: 'Close',
                              onPressed: () => Navigator.pop(ctx),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}
