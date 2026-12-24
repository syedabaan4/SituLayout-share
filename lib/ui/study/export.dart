import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../app_model.dart';
import '../../study/session.dart';
import '../adaptive/controls.dart';

class ExportPanel extends StatefulWidget {
  const ExportPanel({super.key});
  @override
  State<ExportPanel> createState() => _ExportPanelState();
}

class _ExportPanelState extends State<ExportPanel> {
  List<(File, int)> files = [];
  String error = '';
  bool loading = true;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loading) _load();
  }

  Future<void> _load() async {
    final store = context.read<AppModel>().store;
    try {
      final list = await store.files(), rows = <(File, int)>[];
      for (final f in list) {
        rows.add((f, await store.count(f)));
      }
      if (mounted) {
        setState(() {
          files = rows;
          loading = false;
          error = store.error ?? '';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = '$e';
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = context.read<AppModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Export data',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const Text(
          'Save all files to the team’s offline study folder before clearing this phone.',
        ),
        Text(a.store.directory?.path ?? 'Storage not initialized'),
        const SizedBox(height: 16),
        if (loading) const Text('Reading files…'),
        for (final f in files)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text('${f.$1.uri.pathSegments.last}\n${f.$2} rows'),
          ),
        if (files.isEmpty && !loading) const Text('No saved recordings.'),
        Text(error),
        AdaptiveButton(
          id: 'export.share',
          label: 'Share all',
          primary: true,
          onPressed: files.isEmpty
              ? null
              : () async {
                  await a.store.flush();
                  if (a.store.error != null) {
                    setState(() => error = a.store.error!);
                    return;
                  }
                  try {
                    await SharePlus.instance.share(
                      ShareParams(
                        files: files.map((f) => XFile(f.$1.path)).toList(),
                        title: 'SituLayout data',
                      ),
                    );
                  } catch (e) {
                    if (mounted) setState(() => error = '$e');
                  }
                },
        ),
        AdaptiveButton(
          id: 'export.refresh',
          label: 'Refresh',
          onPressed: _load,
        ),
        AdaptiveButton(
          id: 'export.clear',
          label: 'Clear saved data',
          onPressed: () async {
            final choice = await adaptiveSelect(
              context,
              'export.clear',
              'Delete all exported files on this phone?',
              {'cancel': 'Keep files', 'clear': 'Delete all files'},
            );
            if (choice == 'clear') {
              try {
                await a.store.clear();
                await _load();
              } catch (e) {
                if (mounted) setState(() => error = '$e');
              }
            }
          },
        ),
        AdaptiveButton(
          id: 'export.demo',
          label: 'Return to demo',
          onPressed: () {
            a.study.stage = StudyStage.idle;
            a.resetCart();
            a.enter(AppPage.menu);
          },
        ),
      ],
    );
  }
}
