import 'dart:async';
import 'dart:math';

import 'package:light/light.dart';
import 'package:rxdart/rxdart.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../models/sensor_sample.dart';

class SensorService {
  SensorService({
    required this.deviceId,
  });

  final String deviceId;

  final StreamController<SensorSample> _controller =
      StreamController<SensorSample>.broadcast();
  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;
  StreamSubscription<MagnetometerEvent>? _magSub;
  StreamSubscription<AccelerometerEvent>? _simulatedAccelSub;
  StreamSubscription<num>? _lightSub;
  bool _running = false;
  bool _simulate = false;

  Stream<SensorSample> get stream => _controller.stream;

  Future<void> start({
    required int samplingRateHz,
    bool simulate = false,
  }) async {
    if (_running) {
      await stop();
    }
    _simulate = simulate;
    final periodMs = (1000 / samplingRateHz).round();
    final duration = Duration(milliseconds: max(1, periodMs));
    if (simulate) {
      _startSimulation(duration);
    } else {
      _listenSensors(duration);
    }
    _running = true;
  }

  Future<void> stop() async {
    await _accelSub?.cancel();
    await _gyroSub?.cancel();
    await _magSub?.cancel();
    await _lightSub?.cancel();
    await _simulatedAccelSub?.cancel();
    _running = false;
    _simulate = false;
  }

  void _listenSensors(Duration duration) {
    _accelSub = accelerometerEventStream(samplingPeriod: duration).listen(
      (event) {
        _controller.add(
          SensorSample(
            timestamp: DateTime.now(),
            sensor: SensorType.accel,
            x: event.x,
            y: event.y,
            z: event.z,
            accuracy: SensorAccuracy.high,
            deviceId: deviceId,
          ),
        );
      },
    );

    _gyroSub = gyroscopeEventStream(samplingPeriod: duration).listen(
      (event) {
        _controller.add(
          SensorSample(
            timestamp: DateTime.now(),
            sensor: SensorType.gyro,
            x: event.x,
            y: event.y,
            z: event.z,
            accuracy: SensorAccuracy.high,
            deviceId: deviceId,
          ),
        );
      },
    );

    _magSub = magnetometerEventStream(samplingPeriod: duration).listen(
      (event) {
        _controller.add(
          SensorSample(
            timestamp: DateTime.now(),
            sensor: SensorType.mag,
            x: event.x,
            y: event.y,
            z: event.z,
            accuracy: SensorAccuracy.high,
            deviceId: deviceId,
          ),
        );
      },
    );

    final lightSensor = LightSensorManager();
    _lightSub = lightSensor.lightStream(duration).listen((lux) {
      _controller.add(
        SensorSample(
          timestamp: DateTime.now(),
          sensor: SensorType.light,
          lux: lux.toDouble(),
          accuracy: SensorAccuracy.high,
          deviceId: deviceId,
        ),
      );
    });
  }

  void _startSimulation(Duration duration) {
    final random = Random();
    _simulatedAccelSub = Stream<AccelerometerEvent>.periodic(
      duration,
      (count) {
        final t = count / 20.0;
        return AccelerometerEvent(
          sin(t),
          cos(t),
          sin(t * 0.5),
        );
      },
    ).listen((event) {
      _controller.add(
        SensorSample(
          timestamp: DateTime.now(),
          sensor: SensorType.accel,
          x: event.x,
          y: event.y,
          z: event.z,
          accuracy: SensorAccuracy.medium,
          deviceId: deviceId,
        ),
      );
      _controller.add(
        SensorSample(
          timestamp: DateTime.now(),
          sensor: SensorType.gyro,
          x: event.x * 0.1,
          y: event.y * 0.1,
          z: event.z * 0.1,
          accuracy: SensorAccuracy.medium,
          deviceId: deviceId,
        ),
      );
      _controller.add(
        SensorSample(
          timestamp: DateTime.now(),
          sensor: SensorType.mag,
          x: event.x * 0.01,
          y: event.y * 0.01,
          z: event.z * 0.01,
          accuracy: SensorAccuracy.medium,
          deviceId: deviceId,
        ),
      );
      _controller.add(
        SensorSample(
          timestamp: DateTime.now(),
          sensor: SensorType.light,
          lux: 50 + random.nextDouble() * 100,
          accuracy: SensorAccuracy.medium,
          deviceId: deviceId,
        ),
      );
    });
  }

  bool get isRunning => _running;

  bool get simulate => _simulate;

  void dispose() {
    unawaited(stop());
    _controller.close();
  }
}

class LightSensorManager {
  LightSensorManager();

  Stream<num> lightStream(Duration duration) {
    final light = Light();
    final stream = light.lightSensorStream;
    return stream.onErrorResume((error, stackTrace) {
      return Stream<num>.periodic(duration, (count) => 0);
    }).throttleTime(duration);
  }
}
