import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

class PushDeviceStorage {
  const PushDeviceStorage();

  static const _storage = FlutterSecureStorage();
  static const _deviceKey = 'push_device_key';
  static const _enabledKey = 'push_enabled';

  Future<({String installationKey, bool enabled})> read() async {
    var key = await _storage.read(key: _deviceKey);
    if (key == null) {
      key = const Uuid().v4();
      await _storage.write(key: _deviceKey, value: key);
    }
    final enabled = await _storage.read(key: _enabledKey) == 'true';
    return (installationKey: key, enabled: enabled);
  }

  Future<void> saveEnabled(bool enabled) =>
      _storage.write(key: _enabledKey, value: enabled.toString());
}
