import 'package:flutter_test/flutter_test.dart';

import 'package:hardware_serial/data/formatters/formatter_service.dart';
import 'package:hardware_serial/data/models/sensor_sample.dart';

void main() {
  const formatter = FormatterService();

  test('CSV formatting produces comma separated values', () {
    final sample = SensorSample(
      timestamp: DateTime.fromMillisecondsSinceEpoch(1730000000123),
      sensor: SensorType.accel,
      x: 0.013,
      y: -0.982,
      z: 0.041,
      accuracy: SensorAccuracy.high,
      deviceId: 'PHONE123',
    );
    final csv = formatter.format(sample, SampleFormat.csv);
    expect(csv,
        '1730000000123,accel,0.013000,-0.982000,0.041000,,3,PHONE123');
  });

  test('JSONL formatting produces json line', () {
    final sample = SensorSample(
      timestamp: DateTime.fromMillisecondsSinceEpoch(1730000000123),
      sensor: SensorType.gyro,
      x: 0.001,
      y: 0.002,
      z: -0.003,
      accuracy: SensorAccuracy.high,
      deviceId: 'PHONE123',
    );
    final json = formatter.format(sample, SampleFormat.jsonl);
    expect(
      json,
      '{"ts":1730000000123,"sensor":"gyro","accuracy":3,"deviceId":"PHONE123","x":0.001,"y":0.002,"z":-0.003}',
    );
  });
}
