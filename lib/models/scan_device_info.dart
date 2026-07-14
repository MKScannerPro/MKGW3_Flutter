import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// BLE scan result for gateway provisioning.
class ScanDeviceInfo {
  ScanDeviceInfo({
    this.name = '',
    this.mac = '',
    this.rssi = 0,
    this.deviceType = 0,
    this.isFirstConfig = false,
    this.device,
  });

  String name;
  int rssi;
  String mac;
  int deviceType;
  bool isFirstConfig;
  BluetoothDevice? device;

  bool get isV2 => deviceType == 1;

  ScanDeviceInfo copyWith({
    String? name,
    String? mac,
    int? rssi,
    int? deviceType,
    bool? isFirstConfig,
    BluetoothDevice? device,
  }) {
    return ScanDeviceInfo(
      name: name ?? this.name,
      mac: mac ?? this.mac,
      rssi: rssi ?? this.rssi,
      deviceType: deviceType ?? this.deviceType,
      isFirstConfig: isFirstConfig ?? this.isFirstConfig,
      device: device ?? this.device,
    );
  }
}
