import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hardware_serial/data/models/sensor_sample.dart';
import 'package:hardware_serial/presentation/widgets/sensor_value_card.dart';

void main() {
  testWidgets('SensorValueCard shows axis values', (tester) async {
    final sample = SensorSample(
      timestamp: DateTime.now(),
      sensor: SensorType.accel,
      x: 0.1,
      y: 0.2,
      z: 0.3,
      accuracy: SensorAccuracy.high,
      deviceId: 'TEST',
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SensorValueCard(
            title: 'Accelerometer',
            sample: null,
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SensorValueCard(
            title: 'Accelerometer',
            sample: sample,
          ),
        ),
      ),
    );
    expect(find.textContaining('x:'), findsOneWidget);
  });
}
