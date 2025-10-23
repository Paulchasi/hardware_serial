import 'package:device_info_plus/device_info_plus.dart';

class DeviceInfoService {
  DeviceInfoService({DeviceInfoPlugin? plugin})
      : _plugin = plugin ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _plugin;

  Future<String> loadDeviceId() async {
    final info = await _plugin.androidInfo;
    final id = info.id ?? info.device ?? 'UNKNOWN';
    return id;
  }
}
