import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../../context/pipeline.dart';
import '../../core/types.dart';
import '../../study/session.dart';
import '../adaptive/controls.dart';

class StudySetup extends StatefulWidget {
  const StudySetup({super.key});
  @override
  State<StudySetup> createState() => _StudySetupState();
}

class _StudySetupState extends State<StudySetup> {
  final id = TextEditingController(text: '1'),
      notes = TextEditingController(),
      device = TextEditingController();
  bool pilot = false, busy = false;
  String error = '';
  @override
  void dispose() {
    id.dispose();
    notes.dispose();
    device.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = context.read<AppModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Study setup',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const Text(
          'Researcher: agree the route and instructions before starting.',
        ),
        const SizedBox(height: 16),
        for (final e in {
          'Participant number': id,
          'Device note': device,
          'Optional researcher notes': notes,
        }.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TextField(
              controller: e.value,
              keyboardType: e.value == id
                  ? TextInputType.number
                  : TextInputType.text,
              decoration: InputDecoration(labelText: e.key),
              onTap: () => a.taps.hit('study.setup.${e.key}'),
            ),
          ),
        AdaptiveChip(
          id: 'study.pilot',
          label: 'PILOT ${pilot ? 'on' : 'off'}',
          selected: pilot,
          onPressed: () => setState(() => pilot = !pilot),
        ),
        Text(error),
        AdaptiveButton(
          id: 'study.create',
          label: busy ? 'Preparing…' : 'Begin session',
          primary: true,
          onPressed: busy
              ? null
              : () async {
                  final p = int.tryParse(id.text);
                  if (p == null || p < 1 || device.text.trim().isEmpty) {
                    setState(
                      () => error =
                          'Positive participant number and device note required.',
                    );
                    return;
                  }
                  setState(() => busy = true);
                  try {
                    a.sensors.manual.reset();
                    a.sensors.pipeline = Pipeline(a.cfg, a.sensors.manual);
                    a.adapt.channels = const ChannelState();
                    a.adapt.resetControl();
                    await a.study.start(
                      id: p,
                      isPilot: pilot,
                      deviceNote: device.text,
                      researcherNotes: notes.text,
                    );
                  } catch (e) {
                    if (mounted) {
                      setState(() {
                        error = '$e';
                        busy = false;
                      });
                    }
                  }
                },
        ),
        AdaptiveButton(
          id: 'study.cancel_setup',
          label: 'Return to demo',
          onPressed: () {
            a.study.stage = StudyStage.idle;
            a.changed();
          },
        ),
      ],
    );
  }
}
