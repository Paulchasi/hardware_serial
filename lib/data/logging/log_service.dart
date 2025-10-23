import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/sensor_sample.dart';
import 'app_log_entry.dart';

abstract class LogService {
  Stream<List<AppLogEntry>> get logStream;

  void log(LogLevel level, String message);

  Future<File> appendSample(
    SensorSample sample,
    String formatted,
    LogFileFormat format,
  );
}

enum LogFileFormat { csv, jsonl }

class FileLogService implements LogService {
  FileLogService({
    required LogFileFormat initialFormat,
  })  : _formatController = StreamController.broadcast(),
        _logController = StreamController.broadcast(),
        _currentFormat = initialFormat;

  final StreamController<List<AppLogEntry>> _logController;
  final StreamController<LogFileFormat> _formatController;
  final List<AppLogEntry> _entries = <AppLogEntry>[];
  LogFileFormat _currentFormat;
  File? _currentFile;

  @override
  Stream<List<AppLogEntry>> get logStream => _logController.stream;

  Stream<LogFileFormat> get formatStream => _formatController.stream;

  @override
  void log(LogLevel level, String message) {
    final entry = AppLogEntry(
      timestamp: DateTime.now(),
      level: level,
      message: message,
    );
    _entries.add(entry);
    while (_entries.length > 200) {
      _entries.removeAt(0);
    }
    _logController.add(List<AppLogEntry>.unmodifiable(_entries));
  }

  @override
  Future<File> appendSample(
    SensorSample sample,
    String formatted,
    LogFileFormat format,
  ) async {
    if (_currentFormat != format || _currentFile == null) {
      _currentFormat = format;
      _currentFile = await _prepareFile(format);
      _formatController.add(format);
    }
    final file = _currentFile!;
    await file.writeAsString('$formatted\n', mode: FileMode.append, flush: false);
    return file;
  }

  Future<File> _prepareFile(LogFileFormat format) async {
    final directory = await getApplicationDocumentsDirectory();
    final now = DateTime.now();
    final fileName =
        'sensor_${format.name}_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.log';
    final file = File('${directory.path}/$fileName');
    if (!await file.exists()) {
      await file.create(recursive: true);
    }
    return file;
  }

  void dispose() {
    _logController.close();
    _formatController.close();
  }
}
