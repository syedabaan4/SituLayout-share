import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_model.dart';
import '../core/types.dart';
import '../study/session.dart';
import 'adaptive/controls.dart';
import 'calibration_panel.dart';
import 'config_editor.dart';
import 'researcher_access.dart';

Future<void> openResearcher(BuildContext context) async {
  final a = context.read<AppModel>();
  if (a.study.active) {
    final allowed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const ResearcherAccess(),
    );
    if (allowed != true || !context.mounted) return;
  }
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        const FractionallySizedBox(heightFactor: .94, child: ResearcherPanel()),
  );
}

class ResearcherPanel extends StatelessWidget {
  const ResearcherPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>(), c = a.adapt;
    final locked = a.study.locked || a.sensors.recorder.active;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Researcher panel',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Text(
            locked
                ? 'Session controls are locked. Abort to make changes.'
                : 'Demo controls · provisional thresholds',
          ),
          AdaptiveButton(
            id: 'panel.close',
            label: 'Close',
            onPressed: () => Navigator.pop(context),
          ),
          IgnorePointer(
            ignoring: locked,
            child: Opacity(
              opacity: locked ? 0.5 : 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),
                  const Text('Mode override'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      AdaptiveChip(
                        id: 'panel.mode.auto',
                        label: 'Auto',
                        selected: c.forcedMode == null,
                        onPressed: () {
                          c.forcedMode = null;
                          c.refresh();
                        },
                      ),
                      for (final m in LayoutMode.values)
                        AdaptiveChip(
                          id: 'panel.mode.${m.name}',
                          label: m.name,
                          selected: c.forcedMode == m,
                          onPressed: () {
                            c.forcedMode = m;
                            c.refresh();
                          },
                        ),
                    ],
                  ),
                  for (final setting in [
                    'adaptation',
                    'curation',
                    'enlargement',
                    'ignore',
                  ])
                    AdaptiveButton(
                      id: 'panel.$setting',
                      label:
                          '$setting: ${switch (setting) {
                            "adaptation" => c.enabled,
                            "curation" => c.curation,
                            "enlargement" => c.enlargement,
                            _ => a.sensors.manual.ignoreSensors,
                          }}',
                      onPressed: () {
                        switch (setting) {
                          case 'adaptation':
                            c.enabled = !c.enabled;
                          case 'curation':
                            c.curation = !c.curation;
                          case 'enlargement':
                            c.enlargement = !c.enlargement;
                          default:
                            a.sensors.manual.ignoreSensors =
                                !a.sensors.manual.ignoreSensors;
                        }
                        a.sensors.tick();
                        c.refresh();
                      },
                    ),
                  const SizedBox(height: 16),
                  const Text('Simulation floor (hands occupied is simulated)'),
                  for (final hand in [true, false])
                    AdaptiveButton(
                      id: 'panel.sim.$hand',
                      label:
                          '${hand ? 'Hands' : 'Vision'}: ${hand ? a.sensors.manual.hands.name : a.sensors.manual.vision.name}',
                      onPressed: () async {
                        final level = await adaptiveSelect(
                          context,
                          'panel.level',
                          'Availability',
                          {for (final v in Availability.values) v: v.name},
                        );
                        if (level != null) {
                          if (hand) {
                            a.sensors.manual.hands = level;
                          } else {
                            a.sensors.manual.vision = level;
                          }
                          a.sensors.tick();
                        }
                      },
                    ),
                  AdaptiveButton(
                    id: 'panel.thresholds',
                    label: 'Edit thresholds',
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (_) => const FractionallySizedBox(
                        heightFactor: .94,
                        child: ConfigEditor(),
                      ),
                    ),
                  ),
                  AdaptiveButton(
                    id: 'panel.calibration',
                    label: 'Calibration recorder',
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (_) => const FractionallySizedBox(
                        heightFactor: .94,
                        child: CalibrationPanel(),
                      ),
                    ),
                  ),
                  AdaptiveButton(
                    id: 'panel.study',
                    label: 'Study setup',
                    onPressed: a.sensors.recorder.active
                        ? null
                        : () {
                            Navigator.pop(context);
                            a.study.setup();
                          },
                  ),
                  AdaptiveButton(
                    id: 'panel.export',
                    label: 'Export / clear saved data',
                    onPressed: () {
                      Navigator.pop(context);
                      a.study.stage = StudyStage.export;
                      a.changed();
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Live debug', style: TextStyle(fontSize: 22)),
          Text(
            '${c.reason}\nMotion: ${c.motion.name}; std=${a.sensors.latest?.features.std.toStringAsFixed(3)}; cadence=${a.sensors.latest?.features.cadence.toStringAsFixed(2)}\n'
            'Lux: ${a.sensors.light.lux ?? "unavailable"}; accel: ${a.sensors.accel.isAvailable}\n'
            'Raw: ${a.sensors.latest?.raw.hands.name} / ${a.sensors.latest?.raw.vision.name}\n'
            'Hands history: ${a.sensors.pipeline.hands.history.map((p) => p.name).join(", ")}\n'
            'Vision history: ${a.sensors.pipeline.vision.history.map((p) => p.name).join(", ")}\n'
            'Demand: ${c.demand}; pending: ${c.pendingMode?.name ?? "none"}; current: ${c.mode.name}; pin: ${c.pinRemaining} s',
          ),
          Text(a.store.error ?? ''),
          if (a.sensors.recorder.active)
            AdaptiveButton(
              id: 'panel.active_recorder',
              label: 'View / stop active calibration',
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (_) => const FractionallySizedBox(
                  heightFactor: .94,
                  child: CalibrationPanel(),
                ),
              ),
            ),
          if (a.study.active)
            AdaptiveButton(
              id: 'panel.abort',
              label: 'Abort study',
              onPressed: () async {
                final result = await adaptiveSelect(
                  context,
                  'panel.abort',
                  'Abort and retain logs?',
                  {'cancel': 'Continue session', 'abort': 'Abort'},
                );
                if (result == 'abort') {
                  a.taps.flush();
                  await a.study.abort();
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
        ],
      ),
    );
  }
}
