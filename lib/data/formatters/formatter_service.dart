import '../models/sensor_sample.dart';
import '../logging/log_service.dart';

enum SampleFormat { csv, jsonl }

class FormatterService {
  const FormatterService();

  String format(SensorSample sample, SampleFormat format) {
    switch (format) {
      case SampleFormat.csv:
        return sample.toCsv();
      case SampleFormat.jsonl:
        return sample.toJsonLine();
    }
  }

  LogFileFormat toLogFormat(SampleFormat format) {
    switch (format) {
      case SampleFormat.csv:
        return LogFileFormat.csv;
      case SampleFormat.jsonl:
        return LogFileFormat.jsonl;
    }
  }
}
