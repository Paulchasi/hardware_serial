import 'package:flutter/material.dart';

import '../../data/models/sensor_sample.dart';

class SensorValueCard extends StatelessWidget {
  const SensorValueCard({
    super.key,
    required this.title,
    required this.sample,
  });

  final String title;
  final SensorSample? sample;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (sample == null)
              const Text('No data')
            else if (sample!.sensor == SensorType.light)
              Text('${sample!.lux?.toStringAsFixed(2) ?? '--'} lx')
            else
              Text(
                'x: ${sample!.x?.toStringAsFixed(3) ?? '--'}\n'
                'y: ${sample!.y?.toStringAsFixed(3) ?? '--'}\n'
                'z: ${sample!.z?.toStringAsFixed(3) ?? '--'}',
              ),
            const SizedBox(height: 8),
            Text('Accuracy: ${sample?.accuracy.name ?? 'n/a'}'),
          ],
        ),
      ),
    );
  }
}
