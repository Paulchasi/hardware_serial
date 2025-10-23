import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:usb_serial/transaction.dart';
import 'package:usb_serial/usb_serial.dart';

import '../../core/constants/sensor_constants.dart';
import '../controllers/rate_controller.dart';
import '../formatters/formatter_service.dart';
import '../logging/log_service.dart';
import '../models/sensor_sample.dart';
import '../models/usb_device_info.dart';

class UsbSerialState {
  UsbSerialState({
    required this.isConnected,
    this.device,
    required this.baudRate,
  });

  final bool isConnected;
  final UsbDeviceInfo? device;
  final int baudRate;
}

class UsbSerialService {
  UsbSerialService({
    Duration batchInterval = SensorConstants.defaultUsbBatchInterval,
  })  : _deviceController = StreamController<List<UsbDeviceInfo>>.broadcast(),
        _stateController = StreamController<UsbSerialState>.broadcast(),
        _rateController = RateController<String>(window: batchInterval) {
    _rateSubscription = _rateController.stream.listen(_flushBatch);
    _usbEventSub = UsbSerial.usbEventStream?.listen(_handleUsbEvent);
  }

  final StreamController<List<UsbDeviceInfo>> _deviceController;
  final StreamController<UsbSerialState> _stateController;
  final RateController<String> _rateController;
  late final StreamSubscription<List<String>> _rateSubscription;
  StreamSubscription<UsbEvent>? _usbEventSub;
  UsbPort? _port;
  UsbDevice? _currentDevice;
  Transaction<String>? _transaction;
  int _baudRate = 115200;
  final Map<String, UsbDevice> _deviceCache = <String, UsbDevice>{};

  Stream<List<UsbDeviceInfo>> get devicesStream => _deviceController.stream;
  Stream<UsbSerialState> get stateStream => _stateController.stream;

  Future<void> refreshDevices() async {
    final devices = await UsbSerial.listDevices();
    _deviceCache
      ..clear()
      ..addEntries(
        devices.map(
          (device) => MapEntry(device.deviceId.toString(), device),
        ),
      );
    final infos = devices
        .map(
          (device) => UsbDeviceInfo(
            deviceId: device.deviceId.toString(),
            vendorId: device.vid ?? 0,
            productId: device.pid ?? 0,
            manufacturer: device.manufacturerName,
            productName: device.productName,
          ),
        )
        .toList();
    _deviceController.add(infos);
  }

  UsbDevice? resolveDevice(UsbDeviceInfo info) {
    return _deviceCache[info.deviceId];
  }

  Future<bool> connect(
    UsbDevice device, {
    int baudRate = 115200,
  }) async {
    _baudRate = baudRate;
    final hasPermission = await UsbSerial.requestPermission(device);
    if (!hasPermission) {
      return false;
    }
    await disconnect();
    final port = await device.create();
    if (!await port.open()) {
      return false;
    }
    _currentDevice = device;
    await port.setPortParameters(
      baudRate,
      UsbPort.DATABITS_8,
      UsbPort.STOPBITS_1,
      UsbPort.PARITY_NONE,
    );
    await port.setFlowControl(UsbPort.FLOW_CONTROL_OFF);

    _transaction = Transaction.stringTerminated(
      port.inputStream,
      Uint8List.fromList(const [10]),
    );
    _transaction?.stream.listen(
      (data) {
        // Future placeholder for inbound commands.
      },
      onDone: _handleDisconnect,
      onError: (Object error, StackTrace stackTrace) {
        _handleDisconnect();
      },
    );
    _port = port;
    _emitState();
    return true;
  }

  Future<void> disconnect() async {
    await _transaction?.dispose();
    _transaction = null;
    await _port?.close();
    _port = null;
    _currentDevice = null;
    _emitState();
  }

  Future<void> sendSample(
    SensorSample sample,
    FormatterService formatter,
    SampleFormat format,
    LogService logService,
  ) async {
    final line = formatter.format(sample, format);
    _rateController.add(line);
    await logService.appendSample(
      sample,
      line,
      formatter.toLogFormat(format),
    );
  }

  Future<void> _flushBatch(List<String> batch) async {
    if (_port == null || batch.isEmpty) {
      return;
    }
    final payload = batch.join('\n');
    final terminated = '$payload\n';
    final data = Uint8List.fromList(utf8.encode(terminated));
    await _port!.write(data);
  }

  void _emitState() {
    _stateController.add(
      UsbSerialState(
        isConnected: _port != null,
        device: _currentDevice == null
            ? null
            : UsbDeviceInfo(
                deviceId: _currentDevice!.deviceId.toString(),
                vendorId: _currentDevice!.vid ?? 0,
                productId: _currentDevice!.pid ?? 0,
                manufacturer: _currentDevice!.manufacturerName,
                productName: _currentDevice!.productName,
              ),
        baudRate: _baudRate,
      ),
    );
  }

  void _handleUsbEvent(UsbEvent event) {
    if (event.event == UsbEvent.ACTION_USB_DETACHED) {
      if (_currentDevice != null && event.device == _currentDevice) {
        _handleDisconnect();
      }
      refreshDevices();
    } else if (event.event == UsbEvent.ACTION_USB_ATTACHED) {
      refreshDevices();
    }
  }

  void _handleDisconnect() {
    _port = null;
    _transaction?.dispose();
    _transaction = null;
    _currentDevice = null;
    _emitState();
  }

  Future<void> dispose() async {
    await disconnect();
    await _rateSubscription.cancel();
    _rateController.dispose();
    await _usbEventSub?.cancel();
    await _deviceController.close();
    await _stateController.close();
  }
}
