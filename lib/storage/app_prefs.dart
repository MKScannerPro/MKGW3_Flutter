import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../mqtt/mqtt_config.dart';

const String spKeyMqttConfigApp = 'SP_KEY_MQTT_CONFIG_APP';
const String spKeyDevicePassword = 'SP_KEY_PASSWORD';

class AppPrefs {
  AppPrefs(this._prefs);

  final SharedPreferences _prefs;

  static Future<AppPrefs> create() async {
    return AppPrefs(await SharedPreferences.getInstance());
  }

  MqttConfig? getMqttConfig() {
    final raw = _prefs.getString(spKeyMqttConfigApp);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return MqttConfig.fromJson(decoded);
      }
      if (decoded is Map) {
        return MqttConfig.fromJson(
          decoded.map((key, value) => MapEntry(key.toString(), value)),
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<bool> setMqttConfig(MqttConfig config) {
    return _prefs.setString(spKeyMqttConfigApp, jsonEncode(config.toJson()));
  }

  Future<bool> clearMqttConfig() {
    return _prefs.remove(spKeyMqttConfigApp);
  }

  String getDevicePassword() {
    return _prefs.getString(spKeyDevicePassword) ?? '';
  }

  Future<bool> setDevicePassword(String password) {
    return _prefs.setString(spKeyDevicePassword, password);
  }
}
