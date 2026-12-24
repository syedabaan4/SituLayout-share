import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'event_log.dart';

/// Serialized append queue. A failed write retains its buffer and blocks starts.
class FileStore extends ChangeNotifier {
  Directory? directory;
  final Map<String, StringBuffer> _buffers = {};
  final Map<String, int> rowCounts = {};
  String? error;
  Future<void> _queue = Future<void>.value();
  Timer? _flushTimer;
  Future<void> init([Directory? location]) async {
    directory =
        location ??
        Directory(
          '${(await getApplicationDocumentsDirectory()).path}/SituLayout',
        );
    await directory!.create(recursive: true);
    _flushTimer = Timer.periodic(const Duration(seconds: 5), (_) => flush());
  }

  void createCsv(String name, List<String> columns, {String? comment}) {
    _buffers[name] = StringBuffer(
      '${comment == null ? '' : '# $comment\n'}${csvRow(columns)}',
    );
    rowCounts[name] = 0;
  }

  void append(String name, Iterable<Object?> values) {
    _buffers.putIfAbsent(name, StringBuffer.new).write(csvRow(values));
    rowCounts[name] = (rowCounts[name] ?? 0) + 1;
  }

  void textFile(String name, String content) {
    _buffers[name] = StringBuffer(content);
    rowCounts[name] = 0;
  }

  Future<void> flush() {
    _queue = _queue.then((_) async {
      if (directory == null) return;
      try {
        for (final name in _buffers.keys.toList()) {
          final buffer = _buffers[name]!;
          if (buffer.isEmpty) continue;
          final text = buffer.toString();
          await File(
            '${directory!.path}/$name',
          ).writeAsString(text, mode: FileMode.append, flush: true);
          // Producers may append while a write is awaiting I/O.
          _buffers[name] = StringBuffer(
            buffer.toString().substring(text.length),
          );
        }
        error = null;
      } catch (e) {
        error = 'Storage write failed: $e';
      }
      notifyListeners();
    });
    return _queue;
  }

  Future<List<File>> files() async {
    await flush();
    if (directory == null) return [];
    return directory!.list().where((f) => f is File).cast<File>().toList();
  }

  Future<int> count(File f) async {
    if (!f.path.endsWith('.csv')) return 0;
    // Count physical records by CSV quote parity: notes can contain newlines.
    final text = await f.readAsString();
    var quoted = false, records = 0;
    for (var i = 0; i < text.length; i++) {
      if (text[i] == '"') quoted = !quoted;
      if (text[i] == '\n' && !quoted) records++;
    }
    return (records - 1 - (text.startsWith('#') ? 1 : 0)).clamp(0, 1000000000);
  }

  Future<void> clear() async {
    await flush();
    if (error != null) throw StateError(error!);
    for (final file in await files()) {
      await file.delete();
    }
    rowCounts.clear();
    _buffers.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _flushTimer?.cancel();
    super.dispose();
  }
}
