import 'package:flutter/material.dart';

import '../../data/logging/app_log_entry.dart';

class LogConsole extends StatelessWidget {
  const LogConsole({super.key, required this.entries});

  final List<AppLogEntry> entries;

  Color _colorForLevel(LogLevel level) {
    switch (level) {
      case LogLevel.debug:
        return Colors.blueGrey;
      case LogLevel.info:
        return Colors.green;
      case LogLevel.warning:
        return Colors.orange;
      case LogLevel.error:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        height: 200,
        child: ListView.builder(
          itemCount: entries.length,
          itemBuilder: (context, index) {
            final entry = entries[index];
            final color = _colorForLevel(entry.level);
            return Text(
              '[${entry.timestamp.toIso8601String()}] ${entry.message}',
              style: TextStyle(color: color, fontSize: 12),
            );
          },
        ),
      ),
    );
  }
}
