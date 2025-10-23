class AppLogEntry {
  AppLogEntry({
    required this.timestamp,
    required this.level,
    required this.message,
  });

  final DateTime timestamp;
  final LogLevel level;
  final String message;
}

enum LogLevel { debug, info, warning, error }
