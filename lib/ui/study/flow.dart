import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../../study/session.dart';
import '../../study/design.dart';
import '../adaptive/controls.dart';
import '../adaptive/screen.dart';
import 'setup.dart';
import 'export.dart';

class StudyHost extends StatelessWidget {
  const StudyHost({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    if (a.study.stage == StudyStage.idle ||
        a.study.stage == StudyStage.running) {
      return const AdaptiveScreen();
    }
    final s = a.study;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'SituLayout · Study',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              if (s.stage == StudyStage.setup) const StudySetup(),
              if (s.stage == StudyStage.briefing) ...[
                Text(
                  'Task ${s.index + 1} of 4',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                Text(s.scenario),
                const SizedBox(height: 24),
                const Text(
                  'Start when ready. You can review these instructions using the info button. Tap Done after ordering.',
                ),
                const SizedBox(height: 24),
                AdaptiveButton(
                  id: 'study.start',
                  label: 'Start',
                  primary: true,
                  onPressed: a.beginCondition,
                ),
              ],
              if (s.stage == StudyStage.tlx) ...[
                Text(
                  'Workload ${s.tlxIndex + 1} of 6',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  tlxItems[s.tlxIndex].replaceAll('_', ' '),
                  style: const TextStyle(fontSize: 28),
                ),
                Text(
                  s.tlxIndex == 5
                      ? 'How well did you perform? 1 = very poorly, 7 = very well.'
                      : 'How much did you experience? 1 = very low, 7 = very high.',
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (var v = 1; v <= 7; v++)
                      AdaptiveButton(
                        id: 'tlx.${s.tlxIndex}.$v',
                        label: '$v',
                        onPressed: () => s.submitTlx(v),
                      ),
                  ],
                ),
              ],
              if (s.stage == StudyStage.preference) const PreferenceForm(),
              if (s.stage == StudyStage.export) const ExportPanel(),
              if (s.active) ...[
                const SizedBox(height: 40),
                AdaptiveButton(
                  id: 'study.abort',
                  label: 'Abort session',
                  onPressed: () async {
                    final result = await adaptiveSelect(
                      context,
                      'study.abort',
                      'Abort this session?',
                      {
                        'cancel': 'Continue session',
                        'abort': 'Abort and keep logs',
                      },
                    );
                    if (result == 'abort') {
                      a.taps.flush();
                      await s.abort();
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class PreferenceForm extends StatefulWidget {
  const PreferenceForm({super.key});
  @override
  State<PreferenceForm> createState() => _PreferenceFormState();
}

class _PreferenceFormState extends State<PreferenceForm> {
  final comment = TextEditingController();
  String preference = 'No preference';
  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = context.read<AppModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Your preference',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const Text('Which interface would you prefer for these tasks?'),
        const SizedBox(height: 24),
        for (final p in ['Static', 'Adaptive', 'No preference'])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AdaptiveChip(
              id: 'preference.$p',
              label: p,
              selected: preference == p,
              onPressed: () => setState(() => preference = p),
            ),
          ),
        TextField(
          controller: comment,
          maxLines: null,
          decoration: const InputDecoration(labelText: 'Optional comment'),
          onTap: () => a.taps.hit('preference.comment'),
        ),
        const SizedBox(height: 24),
        AdaptiveButton(
          id: 'preference.submit',
          label: 'Finish session',
          primary: true,
          onPressed: () {
            a.taps.flush();
            a.study.finish(preference, comment.text);
          },
        ),
      ],
    );
  }
}
