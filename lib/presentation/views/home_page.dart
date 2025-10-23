import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/sensor_constants.dart';
import '../../data/formatters/formatter_service.dart';
import '../../data/models/sensor_sample.dart';
import '../../data/models/usb_device_info.dart';
import '../viewmodels/home_view_model.dart';
import '../widgets/log_console.dart';
import '../widgets/sensor_value_card.dart';
import 'diagnostics_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  UsbDeviceInfo? _selectedDevice;
  int _baudRate = 115200;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeViewModelProvider);
    final viewModel = ref.read(homeViewModelProvider.notifier);

    _selectedDevice = state.connectedDevice ?? _selectedDevice;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hardware Serial Streamer'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: viewModel.refreshDevices,
          ),
          IconButton(
            icon: const Icon(Icons.developer_board),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DiagnosticsPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: <Widget>[
                _buildFormatSelector(context, state.format, viewModel),
                _buildRateSelector(context, state.samplingRate, viewModel),
                _buildBaudSelector(context),
                _buildSimulationSwitch(context, state.isSimulated, viewModel),
              ],
            ),
            const SizedBox(height: 16),
            _buildUsbSection(context, state, viewModel),
            const SizedBox(height: 16),
            _buildSensorGrid(state.latestSamples),
            const SizedBox(height: 16),
            _buildStats(state),
            const SizedBox(height: 16),
            Text('Logs', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            LogConsole(entries: state.logEntries),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: state.isStreaming
            ? viewModel.stopStreaming
            : () => viewModel.startStreaming(simulate: state.isSimulated),
        label: Text(state.isStreaming ? 'Stop' : 'Start'),
        icon: Icon(state.isStreaming ? Icons.stop : Icons.play_arrow),
      ),
    );
  }

  Widget _buildFormatSelector(
    BuildContext context,
    SampleFormat format,
    HomeViewModel viewModel,
  ) {
    return DropdownButton<SampleFormat>(
      value: format,
      onChanged: (value) {
        if (value != null) {
          viewModel.setFormat(value);
        }
      },
      items: SampleFormat.values
          .map(
            (format) => DropdownMenuItem<SampleFormat>(
              value: format,
              child: Text(format.name.toUpperCase()),
            ),
          )
          .toList(),
    );
  }

  Widget _buildRateSelector(
    BuildContext context,
    int rate,
    HomeViewModel viewModel,
  ) {
    return DropdownButton<int>(
      value: rate,
      onChanged: (value) {
        if (value != null) {
          viewModel.setSamplingRate(value);
        }
      },
      items: SensorConstants.samplingRatesHz
          .map(
            (value) => DropdownMenuItem<int>(
              value: value,
              child: Text('$value Hz'),
            ),
          )
          .toList(),
    );
  }

  Widget _buildBaudSelector(BuildContext context) {
    return DropdownButton<int>(
      value: _baudRate,
      onChanged: (value) {
        if (value != null) {
          setState(() {
            _baudRate = value;
          });
        }
      },
      items: const <int>[9600, 19200, 57600, 115200, 230400, 460800]
          .map(
            (value) => DropdownMenuItem<int>(
              value: value,
              child: Text('$value baud'),
            ),
          )
          .toList(),
    );
  }

  Widget _buildSimulationSwitch(
    BuildContext context,
    bool simulated,
    HomeViewModel viewModel,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const Text('Simulate'),
        Switch(
          value: simulated,
          onChanged: (_) => viewModel.toggleSimulation(),
        ),
      ],
    );
  }

  Widget _buildUsbSection(
    BuildContext context,
    HomeState state,
    HomeViewModel viewModel,
  ) {
    final devices = state.availableDevices;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('USB Serial', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            DropdownButton<UsbDeviceInfo>(
              value: _selectedDevice,
              hint: const Text('Select device'),
              onChanged: (value) {
                setState(() {
                  _selectedDevice = value;
                });
              },
              items: devices
                  .map(
                    (device) => DropdownMenuItem<UsbDeviceInfo>(
                      value: device,
                      child: Text(device.toString()),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: <Widget>[
                ElevatedButton.icon(
                  onPressed: _selectedDevice == null
                      ? null
                      : () => viewModel.connectToDeviceInfo(
                            _selectedDevice!,
                            baudRate: _baudRate,
                          ),
                  icon: const Icon(Icons.usb),
                  label: const Text('Connect'),
                ),
                OutlinedButton.icon(
                  onPressed: state.connectedDevice == null
                      ? null
                      : viewModel.disconnectUsb,
                  icon: const Icon(Icons.link_off),
                  label: const Text('Disconnect'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              state.connectedDevice == null
                  ? 'No device connected'
                  : 'Connected: ${state.connectedDevice}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSensorGrid(Map<SensorType, SensorSample> samples) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 600;
        final children = <Widget>[
          SensorValueCard(
            title: 'Accelerometer',
            sample: samples[SensorType.accel],
          ),
          SensorValueCard(
            title: 'Gyroscope',
            sample: samples[SensorType.gyro],
          ),
          SensorValueCard(
            title: 'Magnetometer',
            sample: samples[SensorType.mag],
          ),
          SensorValueCard(
            title: 'Ambient Light',
            sample: samples[SensorType.light],
          ),
        ];
        if (isWide) {
          return GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            childAspectRatio: 2.2,
            children: children,
          );
        }
        return Column(
          children: children,
        );
      },
    );
  }

  Widget _buildStats(HomeState state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text('Samples/sec'),
                Text(state.samplesPerSecond.toStringAsFixed(1)),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text('USB Lag'),
                Text('${state.usbLag.inMilliseconds} ms'),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: state.sensorRates.entries
                  .map(
                    (entry) => Text(
                      '${entry.key.name}: ${entry.value.toStringAsFixed(1)} Hz',
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
