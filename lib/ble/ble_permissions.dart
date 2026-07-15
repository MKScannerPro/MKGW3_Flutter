import 'dart:async';
import 'dart:io';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

/// Request Bluetooth + location permissions needed for BLE scan.
/// Call at app launch (splash) and again before scanning.
Future<bool> requestBleScanPermissions() async {
  if (Platform.isAndroid) {
    final statuses = await [
      Permission.locationWhenInUse,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();
    return statuses.values.every(_isUsable);
  }

  if (Platform.isIOS) {
    // Ask location and bluetooth one by one so iOS shows both system prompts.
    final location = await Permission.locationWhenInUse.request();
    if (!_isUsable(location)) {
      return false;
    }

    // Initialize CoreBluetooth so the system Bluetooth permission sheet appears.
    // Permission.bluetooth alone often does not trigger the dialog on cold start.
    try {
      await FlutterBluePlus.adapterState
          .first
          .timeout(const Duration(seconds: 4));
    } on TimeoutException {
      // Adapter state may not emit if BT is off; still try explicit request.
    } catch (_) {}

    final bluetooth = await Permission.bluetooth.request();
    return _isUsable(bluetooth);
  }

  return true;
}

bool _isUsable(PermissionStatus status) =>
    status.isGranted || status.isLimited;
