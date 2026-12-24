import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_model.dart';
import '../core/config.dart';
import 'adaptive/controls.dart';

class ConfigEditor extends StatefulWidget {
  const ConfigEditor({super.key});
  @override
  State<ConfigEditor> createState() => _ConfigEditorState();
}

class _ConfigEditorState extends State<ConfigEditor> {
  final fields = <String, TextEditingController>{};
  String? error;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (fields.isEmpty) {
      for (final e in context.read<AppModel>().cfg.values.entries) {
        fields[e.key] = TextEditingController(text: '${e.value}');
      }
    }
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = context.read<AppModel>();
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
          const Text('Thresholds and timing', style: TextStyle(fontSize: 24)),
          const Text(
            'Original amplitude/cadence detector restored. bannerMs controls the demo indicator highlight; study notices are always suppressed.',
          ),
          for (final e in fields.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: TextField(
                controller: e.value,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: e.key),
                onTap: () => a.taps.hit('config.${e.key}'),
              ),
            ),
          if (error != null)
            Text(error!, style: const TextStyle(color: Colors.red)),
          AdaptiveButton(
            id: 'config.reset',
            label: 'Reset defaults',
            onPressed: () {
              for (final e in Cfg.defaults.entries) {
                fields[e.key]!.text = '${e.value}';
              }
            },
          ),
          AdaptiveButton(
            id: 'config.save',
            label: 'Save',
            primary: true,
            onPressed: () async {
              final parsed = <String, num>{};
              for (final e in fields.entries) {
                final v = num.tryParse(e.value.text);
                if (v != null) parsed[e.key] = v;
              }
              final problem = a.cfg.validate(parsed);
              if (problem != null) {
                setState(() => error = problem);
                return;
              }
              final previous = Map<String, num>.from(a.cfg.values);
              try {
                a.cfg.values
                  ..clear()
                  ..addAll(parsed);
                await a.cfg.save();
                await a.sensors.reconfigure();
                a.adapt.refresh();
                if (context.mounted) Navigator.pop(context);
              } catch (e) {
                a.cfg.values
                  ..clear()
                  ..addAll(previous);
                if (mounted) {
                  setState(() => error = 'Could not save configuration: $e');
                }
              }
            },
          ),
        ],
      ),
    );
  }
}
