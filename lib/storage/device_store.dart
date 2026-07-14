import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/gateway_device.dart';

const String spKeyDevices = 'SP_KEY_DEVICES';

class DeviceStore {
  DeviceStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<DeviceStore> create() async {
    return DeviceStore(await SharedPreferences.getInstance());
  }

  List<GatewayDevice> loadDevices() {
    final raw = _prefs.getString(spKeyDevices);
    if (raw == null || raw.trim().isEmpty) {
      return [];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return [];
      }
      return decoded
          .whereType<Map>()
          .map(
            (item) => GatewayDevice.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveDevices(List<GatewayDevice> devices) async {
    final encoded = jsonEncode(devices.map((device) => device.toJson()).toList());
    await _prefs.setString(spKeyDevices, encoded);
  }

  GatewayDevice? findByMac(String mac) {
    final normalized = mac.toLowerCase();
    for (final device in loadDevices()) {
      if (device.mac.toLowerCase() == normalized) {
        return device;
      }
    }
    return null;
  }

  Future<GatewayDevice> addDevice(GatewayDevice device) async {
    final devices = loadDevices();
    final existingIndex = devices.indexWhere(
      (item) => item.mac.toLowerCase() == device.mac.toLowerCase(),
    );
    if (existingIndex >= 0) {
      final existing = devices[existingIndex];
      device.id = existing.id;
      devices[existingIndex] = device;
    } else {
      device.id = _nextId(devices);
      devices.insert(0, device);
    }
    await saveDevices(devices);
    return device;
  }

  Future<bool> updateDevice(GatewayDevice device) async {
    final devices = loadDevices();
    final index = devices.indexWhere(
      (item) => item.mac.toLowerCase() == device.mac.toLowerCase(),
    );
    if (index < 0) {
      return false;
    }
    if (device.id == 0) {
      device.id = devices[index].id;
    }
    devices[index] = device;
    await saveDevices(devices);
    return true;
  }

  Future<bool> removeDevice(String mac) async {
    final devices = loadDevices();
    final initialLength = devices.length;
    devices.removeWhere((item) => item.mac.toLowerCase() == mac.toLowerCase());
    if (devices.length == initialLength) {
      return false;
    }
    await saveDevices(devices);
    return true;
  }

  int _nextId(List<GatewayDevice> devices) {
    var maxId = 0;
    for (final device in devices) {
      if (device.id > maxId) {
        maxId = device.id;
      }
    }
    return maxId + 1;
  }
}
