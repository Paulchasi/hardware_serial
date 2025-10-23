import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rxdart/rxdart.dart';
import 'package:usb_serial/usb_serial.dart';

import '../../core/constants/sensor_constants.dart';
import '../../data/formatters/formatter_service.dart';
import '../../data/logging/app_log_entry.dart';
import '../../data/logging/log_service.dart';
import '../../data/models/sensor_sample.dart';
import '../../data/models/usb_device_info.dart';
import '../../data/services/device_info_service.dart';
import '../../data/services/sensor_service.dart';
import '../../data/services/usb_serial_service.dart';

class HomeState {
  const HomeState({
    required this.availableDevices,
    required this.connectedDevice,
    required this.isStreaming,
    required this.samplingRate,
    required this.format,
    required this.logEntries,
    required this.samplesPerSecond,
    required this.usbLag,
    required this.deviceId,
    required this.isSimulated,
    required this.latestSamples,
    required this.sensorRates,
  });

  final List<UsbDeviceInfo> availableDevices;
  final UsbDeviceInfo? connectedDevice;
  final bool isStreaming;
  final int samplingRate;
  final SampleFormat format;
  final List<AppLogEntry> logEntries;
  final double samplesPerSecond;
  final Duration usbLag;
  final String deviceId;
  final bool isSimulated;
  final Map<SensorType, SensorSample> latestSamples;
  final Map<SensorType, double> sensorRates;

  HomeState copyWith({
    List<UsbDeviceInfo>? availableDevices,
    UsbDeviceInfo? connectedDevice,
    bool? isStreaming,
    int? samplingRate,
    SampleFormat? format,
    List<AppLogEntry>? logEntries,
    double? samplesPerSecond,
    Duration? usbLag,
    String? deviceId,
    bool? isSimulated,
    Map<SensorType, SensorSample>? latestSamples,
    Map<SensorType, double>? sensorRates,
  }) {
    return HomeState(
      availableDevices: availableDevices ?? this.availableDevices,
      connectedDevice: connectedDevice ?? this.connectedDevice,
      isStreaming: isStreaming ?? this.isStreaming,
      samplingRate: samplingRate ?? this.samplingRate,
      format: format ?? this.format,
      logEntries: logEntries ?? this.logEntries,
      samplesPerSecond: samplesPerSecond ?? this.samplesPerSecond,
      usbLag: usbLag ?? this.usbLag,
      deviceId: deviceId ?? this.deviceId,
      isSimulated: isSimulated ?? this.isSimulated,
      latestSamples: latestSamples ?? this.latestSamples,
      sensorRates: sensorRates ?? this.sensorRates,
    );
  }
}

final deviceIdProvider = FutureProvider<String>((ref) async {
  final service = ref.watch(deviceInfoServiceProvider);
  return service.loadDeviceId();
});

final formatterServiceProvider = Provider<FormatterService>((ref) {
  return const FormatterService();
});

final logServiceProvider = Provider<LogService>((ref) {
  final service = FileLogService(initialFormat: LogFileFormat.csv);
  ref.onDispose(service.dispose);
  return service;
});

final deviceInfoServiceProvider = Provider<DeviceInfoService>((ref) {
  return DeviceInfoService();
});

final usbSerialServiceProvider = Provider<UsbSerialService>((ref) {
  final service = UsbSerialService();
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});

final homeViewModelProvider =
    StateNotifierProvider<HomeViewModel, HomeState>((ref) {
  final deviceId = ref.watch(deviceIdProvider).maybeWhen(
        data: (id) => id,
        orElse: () => SensorConstants.defaultDeviceId,
      );
  final sensorService = SensorService(deviceId: deviceId);
  ref.onDispose(sensorService.dispose);
  final usbService = ref.watch(usbSerialServiceProvider);
  final formatter = ref.watch(formatterServiceProvider);
  final logService = ref.watch(logServiceProvider);
  return HomeViewModel(
    sensorService: sensorService,
    usbSerialService: usbService,
    formatterService: formatter,
    logService: logService,
    initialDeviceId: deviceId,
  );
});

class HomeViewModel extends StateNotifier<HomeState> {
  HomeViewModel({
    required SensorService sensorService,
    required UsbSerialService usbSerialService,
    required FormatterService formatterService,
    required LogService logService,
    required String initialDeviceId,
  })  : _sensorService = sensorService,
        _usbSerialService = usbSerialService,
        _formatterService = formatterService,
        _logService = logService,
        super(
          HomeState(
            availableDevices: const <UsbDeviceInfo>[],
            connectedDevice: null,
            isStreaming: false,
            samplingRate: SensorConstants.defaultSamplingRateHz,
            format: SampleFormat.csv,
            logEntries: const <AppLogEntry>[],
            samplesPerSecond: 0,
            usbLag: Duration.zero,
            deviceId: initialDeviceId,
            isSimulated: false,
            latestSamples: const <SensorType, SensorSample>{},
            sensorRates: const <SensorType, double>{},
          ),
        ) {
    _subscriptions.add(
      _usbSerialService.devicesStream.listen((devices) {
        state = state.copyWith(availableDevices: devices);
      }),
    );
    _subscriptions.add(
      _usbSerialService.stateStream.listen((usbState) {
        state = state.copyWith(connectedDevice: usbState.device);
      }),
    );
    _subscriptions.add(
      _logService.logStream.listen((entries) {
        state = state.copyWith(logEntries: entries);
      }),
    );
    _sensorSubscription = _sensorService.stream
        .bufferTime(const Duration(seconds: 1))
        .listen(_handleSamples);
    unawaited(_usbSerialService.refreshDevices());
  }

  final SensorService _sensorService;
  final UsbSerialService _usbSerialService;
  final FormatterService _formatterService;
  final LogService _logService;
  final List<StreamSubscription<dynamic>> _subscriptions = <StreamSubscription<dynamic>>[];
  StreamSubscription<List<SensorSample>>? _sensorSubscription;
  bool _simulate = false;

  Future<void> setFormat(SampleFormat format) async {
    state = state.copyWith(format: format);
  }

  Future<void> setSamplingRate(int rate) async {
    state = state.copyWith(samplingRate: rate);
    if (state.isStreaming) {
      await stopStreaming();
      await startStreaming(simulate: _simulate);
    }
  }

  Future<void> toggleSimulation() async {
    _simulate = !_simulate;
    state = state.copyWith(isSimulated: _simulate);
    if (state.isStreaming) {
      await stopStreaming();
      await startStreaming(simulate: _simulate);
    }
  }

  Future<void> startStreaming({bool simulate = false}) async {
    await _sensorService.start(
      samplingRateHz: state.samplingRate,
      simulate: simulate,
    );
    state = state.copyWith(isStreaming: true, isSimulated: simulate);
  }

  Future<void> stopStreaming() async {
    await _sensorService.stop();
    state = state.copyWith(isStreaming: false);
  }

  Future<void> connectToDevice(UsbDevice device, {int baudRate = 115200}) async {
    final result = await _usbSerialService.connect(device, baudRate: baudRate);
    if (!result) {
      _logService.log(LogLevel.error, 'USB connection failed');
    } else {
      _logService.log(LogLevel.info, 'Connected to USB device ${device.deviceId}');
    }
  }

  Future<void> connectToDeviceInfo(
    UsbDeviceInfo info, {
    int baudRate = 115200,
  }) async {
    final device = _usbSerialService.resolveDevice(info);
    if (device == null) {
      _logService.log(LogLevel.error, 'Device not found for id ${info.deviceId}');
      return;
    }
    await connectToDevice(device, baudRate: baudRate);
  }

  Future<void> refreshDevices() async {
    await _usbSerialService.refreshDevices();
  }

  Future<void> disconnectUsb() async {
    await _usbSerialService.disconnect();
  }

  void _handleSamples(List<SensorSample> samples) {
    if (samples.isEmpty) {
      return;
    }
    final now = DateTime.now();
    final firstTs = samples.first.timestamp;
    final lag = now.difference(firstTs);
    final formattedLag = lag.isNegative ? Duration.zero : lag;
    final latest = Map<SensorType, SensorSample>.from(state.latestSamples);
    final perSensor = <SensorType, double>{};
    for (final sample in samples) {
      unawaited(
        _usbSerialService.sendSample(
          sample,
          _formatterService,
          state.format,
          _logService,
        ),
      );
      latest[sample.sensor] = sample;
      perSensor.update(sample.sensor, (value) => value + 1, ifAbsent: () => 1);
    }
    final rate = samples.length.toDouble();
    final normalized = perSensor.map(
      (key, value) => MapEntry(key, value.toDouble()),
    );
    state = state.copyWith(
      samplesPerSecond: rate,
      usbLag: formattedLag,
      latestSamples: latest,
      sensorRates: normalized,
    );
  }

  @override
  void dispose() {
    unawaited(_sensorSubscription?.cancel());
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }
}
