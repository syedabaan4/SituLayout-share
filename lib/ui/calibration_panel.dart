import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_model.dart';
import '../core/types.dart';
import 'adaptive/controls.dart';

class CalibrationPanel extends StatefulWidget {
  const CalibrationPanel({super.key});
  @override
  State<CalibrationPanel> createState() => _CalibrationPanelState();
}

class _CalibrationPanelState extends State<CalibrationPanel> {
  final participant = TextEditingController(text: '1'),
      device = TextEditingController(),
      hold = TextEditingController(text: 'one_hand'),
      duration = TextEditingController(text: '30');
  String label = 'still_seated', error = '';
  bool protocol = false;
  @override
  void dispose() {
    participant.dispose();
    device.dispose();
    hold.dispose();
    duration.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>(), r = a.sensors.recorder;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Calibration recorder',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const Text(
            'Hold the phone as in the task. Follow the timed label. Raw gravity-removed samples are always saved. '
            'Protocol includes running: use only where safe, or record individual seated / walking segments.',
          ),
          for (final e in {
            'Participant': participant,
            'Device note': device,
            'Hold style': hold,
            'Duration per segment (s)': duration,
          }.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: TextField(
                controller: e.value,
                enabled: !r.active,
                decoration: InputDecoration(labelText: e.key),
                onTap: () => a.taps.hit('calibration.${e.key}'),
              ),
            ),
          AdaptiveButton(
            id: 'calibration.label',
            label: 'Label: $label',
            onPressed: r.active
                ? null
                : () async {
                    final v = await adaptiveSelect(
                      context,
                      'calibration.label',
                      'Ground-truth label',
                      {
                        for (final s in [
                          'still_seated',
                          'walking_hand',
                          'running',
                          'other',
                        ])
                          s: s,
                      },
                    );
                    if (v != null) setState(() => label = v);
                  },
          ),
          AdaptiveButton(
            id: 'calibration.protocol',
            label: 'Timed 5-segment protocol: ${protocol ? 'on' : 'off'}',
            onPressed: r.active
                ? null
                : () => setState(() => protocol = !protocol),
          ),
          Text(
            r.active ? 'RECORDING: ${r.label} · ${r.remaining} s' : 'Idle',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Text(error),
          AdaptiveButton(
            id: 'calibration.start',
            label: 'Start recording',
            primary: true,
            onPressed: r.active
                ? null
                : () async {
                    final seconds = int.tryParse(duration.text),
                        p = int.tryParse(participant.text);
                    if (seconds == null ||
                        seconds < 5 ||
                        p == null ||
                        p < 1 ||
                        device.text.trim().isEmpty ||
                        hold.text.trim().isEmpty) {
                      setState(
                        () => error =
                            'Positive participant, duration ≥5 s, device and hold style required.',
                      );
                      return;
                    }
                    if (!a.sensors.accel.isAvailable ||
                        a.sensors.manual.ignoreSensors ||
                        a.sensors.manual.hands != Availability.available ||
                        a.sensors.manual.vision != Availability.available ||
                        a.adapt.forcedMode != null ||
                        a.adapt.pinRemaining > 0 ||
                        !a.adapt.enabled) {
                      setState(
                        () => error =
                            'Calibration needs live accelerometer, Auto, adaptation on, no pin or simulated floors.',
                      );
                      return;
                    }
                    try {
                      // Match offline confirmation's cold start for each recording.
                      a.sensors.resetInference();
                      a.adapt.refresh();
                      await r.start(
                        participantId: '$p',
                        deviceNote: device.text,
                        holdStyle: hold.text,
                        selectedLabel: label,
                        duration: seconds,
                        protocol: protocol,
                      );
                    } catch (e) {
                      if (mounted) setState(() => error = '$e');
                    }
                  },
          ),
          AdaptiveButton(
            id: 'calibration.stop',
            label: 'Stop recording',
            onPressed: r.active ? () => r.stop(interrupted: true) : null,
          ),
          AdaptiveButton(
            id: 'calibration.close',
            label: 'Close',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
