class SensorConstants {
  SensorConstants._();

  static const defaultDeviceId = 'UNKNOWN_DEVICE';

  static const samplingRatesHz = <int>{10, 25, 50, 100};

  static const defaultSamplingRateHz = 50;

  static const defaultUsbBatchInterval = Duration(milliseconds: 20);

  static const logBufferSize = 200;
}
