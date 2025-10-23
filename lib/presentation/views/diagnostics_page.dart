import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../viewmodels/home_view_model.dart';

class DiagnosticsPage extends ConsumerWidget {
  const DiagnosticsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeViewModelProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Diagnostics'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            child: ListTile(
              title: const Text('Total samples per second'),
              subtitle: Text(state.samplesPerSecond.toStringAsFixed(2)),
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('USB Lag (p50 estimate)'),
              subtitle: Text('${state.usbLag.inMilliseconds} ms'),
            ),
          ),
          const SizedBox(height: 16),
          Text('Per-sensor rate', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          DataTable(
            columns: const <DataColumn>[
              DataColumn(label: Text('Sensor')),
              DataColumn(label: Text('Rate (Hz)')),
            ],
            rows: state.sensorRates.entries
                .map(
                  (entry) => DataRow(
                    cells: <DataCell>[
                      DataCell(Text(entry.key.name)),
                      DataCell(Text(entry.value.toStringAsFixed(2))),
                    ],
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              title: const Text('Simulation mode'),
              subtitle: Text(state.isSimulated ? 'Enabled' : 'Disabled'),
            ),
          ),
        ],
      ),
    );
  }
}
