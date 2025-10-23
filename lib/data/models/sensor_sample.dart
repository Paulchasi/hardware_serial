import 'dart:convert';

import 'package:intl/intl.dart';

enum SensorType { accel, gyro, mag, light }

enum SensorAccuracy {
  unreliable,
  low,
  medium,
  high,
}

SensorAccuracy mapAndroidAccuracy(int? accuracy) {
  switch (accuracy) {
    case 3:
      return SensorAccuracy.high;
    case 2:
      return SensorAccuracy.medium;
    case 1:
      return SensorAccuracy.low;
    default:
      return SensorAccuracy.unreliable;
  }
}

class SensorSample {
  SensorSample({
    required this.timestamp,
    required this.sensor,
    this.x,
    this.y,
    this.z,
    this.lux,
    required this.accuracy,
    required this.deviceId,
  });

  factory SensorSample.accel({
    required DateTime timestamp,
    required double x,
    required double y,
    required double z,
    required SensorAccuracy accuracy,
    required String deviceId,
  }) => SensorSample(
        timestamp: timestamp,
        sensor: SensorType.accel,
        x: x,
        y: y,
        z: z,
        accuracy: accuracy,
        deviceId: deviceId,
      );

  factory SensorSample.light({
    required DateTime timestamp,
    required double lux,
    required SensorAccuracy accuracy,
    required String deviceId,
  }) => SensorSample(
        timestamp: timestamp,
        sensor: SensorType.light,
        lux: lux,
        accuracy: accuracy,
        deviceId: deviceId,
      );

  final DateTime timestamp;
  final SensorType sensor;
  final double? x;
  final double? y;
  final double? z;
  final double? lux;
  final SensorAccuracy accuracy;
  final String deviceId;

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'ts': timestamp.millisecondsSinceEpoch,
      'sensor': sensor.name,
      'accuracy': _accuracyValue,
      'deviceId': deviceId,
    };
    if (lux != null) {
      data['lux'] = lux;
    }
    if (x != null) {
      data['x'] = x;
    }
    if (y != null) {
      data['y'] = y;
    }
    if (z != null) {
      data['z'] = z;
    }
    return data;
  }

  String toCsv() {
    final buffer = StringBuffer()
      ..write(timestamp.millisecondsSinceEpoch)
      ..write(',')
      ..write(sensor.name)
      ..write(',')
      ..write(x?.toStringAsFixed(6) ?? '')
      ..write(',')
      ..write(y?.toStringAsFixed(6) ?? '')
      ..write(',')
      ..write(z?.toStringAsFixed(6) ?? '')
      ..write(',')
      ..write(lux != null ? NumberFormat('0.###').format(lux) : '')
      ..write(',')
      ..write(_accuracyValue)
      ..write(',')
      ..write(deviceId);
    return buffer.toString();
  }

  String toJsonLine() => jsonEncode(toJson());

  int get _accuracyValue {
    switch (accuracy) {
      case SensorAccuracy.high:
        return 3;
      case SensorAccuracy.medium:
        return 2;
      case SensorAccuracy.low:
        return 1;
      case SensorAccuracy.unreliable:
        return 0;
    }
  }
}
