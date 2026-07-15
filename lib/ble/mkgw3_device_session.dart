import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:mkgw3_flutter/ble/mkgw3_ble_client.dart';
import 'package:mkgw3_flutter/ble/mkgw3_params_key.dart';
import 'package:mkgw3_flutter/ble/mkgw3_uuids.dart';

/// Scan / session metadata for a connected MKGW3 gateway.
class Mkgw3DeviceInfo {
  Mkgw3DeviceInfo({
    required this.name,
    required this.mac,
    required this.deviceType,
    required this.isFirstConfig,
    required this.rssi,
    required this.bluetoothDevice,
  });

  final String name;
  final String mac;
  final int deviceType;
  final bool isFirstConfig;
  final int rssi;
  final BluetoothDevice bluetoothDevice;

  /// Parses advertisement fields aligned with Android `DeviceScannerKgw3Activity`.
  static Mkgw3DeviceInfo? fromScanResult({
    required ScanResult scanResult,
    required String mac,
  }) {
    final record = scanResult.advertisementData;
    final serviceData = record.serviceData;
    final advUuid = Guid(Mkgw3Uuids.advServiceData);
    final advBytes = serviceData[advUuid];
    if (advBytes == null || advBytes.length != 1) {
      return null;
    }

    final deviceType = advBytes[0] & 0xFF;
    if (deviceType != 0 && deviceType != 1) {
      return null;
    }

    final manufacturerData = record.manufacturerData;
    final isFirstConfig = manufacturerData.isEmpty ||
        manufacturerData.containsKey(0xAA0F);

    return Mkgw3DeviceInfo(
      name: record.advName.isNotEmpty
          ? record.advName
          : scanResult.device.platformName,
      mac: mac,
      deviceType: deviceType,
      isFirstConfig: isFirstConfig,
      rssi: scanResult.rssi,
      bluetoothDevice: scanResult.device,
    );
  }
}

/// High-level session wrapper around [Mkgw3BleClient].
class Mkgw3DeviceSession {
  Mkgw3DeviceSession._({
    required this.deviceInfo,
    required this.client,
  });

  final Mkgw3DeviceInfo deviceInfo;
  final Mkgw3BleClient client;

  static Mkgw3DeviceSession? _active;
  static Mkgw3DeviceSession? get active => _active;

  static Future<Mkgw3DeviceSession> connect({
    required Mkgw3DeviceInfo deviceInfo,
    required String password,
  }) async {
    final client = Mkgw3BleClient();
    await client.connectWithRetry(deviceInfo.bluetoothDevice);

    final verified = await client.verifyPassword(password);
    if (!verified) {
      await client.disconnect();
      throw Mkgw3BleException('Password verification failed');
    }

    final session = Mkgw3DeviceSession._(
      deviceInfo: deviceInfo,
      client: client,
    );
    _active = session;
    return session;
  }

  Future<void> disconnect() async {
    await client.disconnect();
    if (_active == this) {
      _active = null;
    }
  }

  Future<bool> verifyPassword(String password) => client.verifyPassword(password);

  // ---------------------------------------------------------------------------
  // Device actions
  // ---------------------------------------------------------------------------

  Future<bool> exitConfigMode() =>
      client.writeParam(Mkgw3ParamsKey.exitConfigMode.code, const []);

  Future<bool> reboot() =>
      client.writeParam(Mkgw3ParamsKey.reboot.code, const []);

  // ---------------------------------------------------------------------------
  // MQTT
  // ---------------------------------------------------------------------------

  Future<bool> setMqttHost(String host) =>
      client.writeStringParam(Mkgw3ParamsKey.mqttHost.code, host);

  Future<bool> setMqttPort(int port) =>
      client.writeU16(Mkgw3ParamsKey.mqttPort.code, port);

  Future<bool> setMqttClientId(String clientId) =>
      client.writeStringParam(Mkgw3ParamsKey.mqttClientId.code, clientId);

  Future<bool> setMqttUsername(String username) =>
      client.writeLongString(Mkgw3ParamsKey.mqttUsername.code, username);

  Future<bool> setMqttPassword(String password) =>
      client.writeLongString(Mkgw3ParamsKey.mqttPassword.code, password);

  Future<bool> setMqttCleanSession(int enable) =>
      client.writeU8(Mkgw3ParamsKey.mqttCleanSession.code, enable);

  Future<bool> setMqttKeepAlive(int seconds) =>
      client.writeU8(Mkgw3ParamsKey.mqttKeepAlive.code, seconds);

  Future<bool> setMqttQos(int qos) =>
      client.writeU8(Mkgw3ParamsKey.mqttQos.code, qos);

  Future<bool> setMqttSubscribeTopic(String topic) =>
      client.writeStringParam(Mkgw3ParamsKey.mqttSubscribeTopic.code, topic);

  Future<bool> setMqttPublishTopic(String topic) =>
      client.writeStringParam(Mkgw3ParamsKey.mqttPublishTopic.code, topic);

  Future<bool> setMqttLwtEnable(int enable) =>
      client.writeU8(Mkgw3ParamsKey.mqttLwtEnable.code, enable);

  Future<bool> setMqttLwtQos(int qos) =>
      client.writeU8(Mkgw3ParamsKey.mqttLwtQos.code, qos);

  Future<bool> setMqttLwtRetain(int retain) =>
      client.writeU8(Mkgw3ParamsKey.mqttLwtRetain.code, retain);

  Future<bool> setMqttLwtTopic(String topic) =>
      client.writeStringParam(Mkgw3ParamsKey.mqttLwtTopic.code, topic);

  Future<bool> setMqttLwtPayload(String payload) =>
      client.writeStringParam(Mkgw3ParamsKey.mqttLwtPayload.code, payload);

  Future<bool> setMqttConnectMode(int mode) =>
      client.writeU8(Mkgw3ParamsKey.mqttConnectMode.code, mode);

  Future<bool> setMqttCa(String ca) =>
      client.writeLongString(Mkgw3ParamsKey.mqttCa.code, ca);

  Future<bool> setMqttCaBytes(List<int> data) =>
      client.writeLongParam(Mkgw3ParamsKey.mqttCa.code, data);

  Future<bool> setMqttClientCert(String cert) =>
      client.writeLongString(Mkgw3ParamsKey.mqttClientCert.code, cert);

  Future<bool> setMqttClientCertBytes(List<int> data) =>
      client.writeLongParam(Mkgw3ParamsKey.mqttClientCert.code, data);

  Future<bool> setMqttClientKey(String key) =>
      client.writeLongString(Mkgw3ParamsKey.mqttClientKey.code, key);

  Future<bool> setMqttClientKeyBytes(List<int> data) =>
      client.writeLongParam(Mkgw3ParamsKey.mqttClientKey.code, data);

  // ---------------------------------------------------------------------------
  // Network / Wi-Fi
  // ---------------------------------------------------------------------------

  Future<bool> setNetworkType(int type) =>
      client.writeU8(Mkgw3ParamsKey.networkType.code, type);

  Future<bool> setWifiSsid(String ssid) =>
      client.writeStringParam(Mkgw3ParamsKey.wifiSsid.code, ssid);

  Future<bool> setWifiPassword(String password) =>
      client.writeStringParam(Mkgw3ParamsKey.wifiPassword.code, password);

  Future<bool> setWifiEapType(int type) =>
      client.writeU8(Mkgw3ParamsKey.wifiEapType.code, type);

  Future<bool> setWifiEapUsername(String username) =>
      client.writeStringParam(Mkgw3ParamsKey.wifiEapUsername.code, username);

  Future<bool> setWifiEapPassword(String password) =>
      client.writeStringParam(Mkgw3ParamsKey.wifiEapPassword.code, password);

  Future<bool> setWifiEapDomainId(String domainId) =>
      client.writeStringParam(Mkgw3ParamsKey.wifiEapDomainId.code, domainId);

  Future<bool> setWifiEapVerifyService(int enable) =>
      client.writeU8(Mkgw3ParamsKey.wifiEapVerifyService.code, enable);

  Future<bool> setWifiCaBytes(List<int> data) =>
      client.writeLongParam(Mkgw3ParamsKey.wifiCa.code, data);

  Future<bool> setWifiClientCertBytes(List<int> data) =>
      client.writeLongParam(Mkgw3ParamsKey.wifiClientCert.code, data);

  Future<bool> setWifiClientKeyBytes(List<int> data) =>
      client.writeLongParam(Mkgw3ParamsKey.wifiClientKey.code, data);

  Future<bool> setWifiDhcp(int enable) =>
      client.writeU8(Mkgw3ParamsKey.wifiDhcp.code, enable);

  Future<bool> setEthernetDhcp(int enable) =>
      client.writeU8(Mkgw3ParamsKey.ethernetDhcp.code, enable);

  Future<bool> startWifiSearch() =>
      client.writeParam(Mkgw3ParamsKey.wifiSearch.code, const []);

  // ---------------------------------------------------------------------------
  // NTP
  // ---------------------------------------------------------------------------

  Future<bool> setNtpEnable(int enable) =>
      client.writeU8(Mkgw3ParamsKey.ntpEnable.code, enable);

  Future<bool> setNtpUrl(String url) =>
      client.writeStringParam(Mkgw3ParamsKey.ntpUrl.code, url);

  Future<bool> setNtpTimeZone(int timezone) =>
      client.writeU8(Mkgw3ParamsKey.ntpTimeZone.code, timezone);

  // ---------------------------------------------------------------------------
  // GATT Device Information (180A)
  // ---------------------------------------------------------------------------

  Future<String> readModelNumber() => client.readModelNumber();

  Future<String> readFirmwareRevision() => client.readFirmwareRevision();

  Future<String> readHardwareRevision() => client.readHardwareRevision();

  Future<String> readSoftwareRevision() => client.readSoftwareRevision();

  Future<String> readManufacturerName() => client.readManufacturerName();

  // ---------------------------------------------------------------------------
  // Params read helpers
  // ---------------------------------------------------------------------------

  Future<Mkgw3ParamResult> readDeviceName() =>
      client.readParam(Mkgw3ParamsKey.deviceName.code);

  Future<Mkgw3ParamResult> readBleMac() =>
      client.readParam(Mkgw3ParamsKey.bleMac.code);

  Future<Mkgw3ParamResult> readWifiMac() =>
      client.readParam(Mkgw3ParamsKey.wifiMac.code);

  Future<Mkgw3ParamResult> readEthernetMac() =>
      client.readParam(Mkgw3ParamsKey.ethernetMac.code);

  Future<Mkgw3ParamResult> readDeviceMode() =>
      client.readParam(Mkgw3ParamsKey.deviceMode.code);
}
