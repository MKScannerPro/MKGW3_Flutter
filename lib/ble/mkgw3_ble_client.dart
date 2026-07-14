import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:mkgw3_flutter/ble/mkgw3_params_key.dart';
import 'package:mkgw3_flutter/ble/mkgw3_protocol_codec.dart';
import 'package:mkgw3_flutter/ble/mkgw3_uuids.dart';

const _logTag = '[MKGW3 BLE]';

class Mkgw3DisconnectEvent {
  const Mkgw3DisconnectEvent({
    required this.type,
    required this.message,
    this.fromNotification = true,
  });

  final int type;
  final String message;
  final bool fromNotification;

  static Mkgw3DisconnectEvent? fromNotificationBytes(List<int> value) {
    if (value.length < 5) {
      return null;
    }
    if (value[0] != Mkgw3ProtocolCodec.headSingle ||
        value[1] != Mkgw3ProtocolCodec.flagNotify ||
        value[3] != 0x01) {
      return null;
    }
    final type = value[4] & 0xFF;
    return Mkgw3DisconnectEvent(
      type: type,
      message: _messageForType(type),
      fromNotification: true,
    );
  }

  static String _messageForType(int type) {
    switch (type) {
      case 1:
        return 'The device is disconnected!';
      case 2:
        return 'Password changed successfully! Please reconnect the device.';
      case 3:
        return 'No data communication for 3 minutes, the device is disconnected.';
      case 4:
        return 'Reboot successfully!\nPlease reconnect the device.';
      case 5:
        return 'Factory reset successfully!\nPlease reconnect the device.';
      default:
        return 'The device disconnected!';
    }
  }

  static const generic = Mkgw3DisconnectEvent(
    type: 0,
    message: 'The device disconnected!',
    fromNotification: false,
  );
}

class Mkgw3ParamResult {
  const Mkgw3ParamResult({
    required this.key,
    required this.data,
    required this.raw,
  });

  final int key;
  final List<int> data;
  final List<int> raw;
}

class Mkgw3BleClient {
  BluetoothDevice? _device;
  BluetoothCharacteristic? _passwordChar;
  BluetoothCharacteristic? _disconnectChar;
  BluetoothCharacteristic? _paramsChar;
  BluetoothCharacteristic? _modelNumberChar;
  BluetoothCharacteristic? _firmwareRevisionChar;
  BluetoothCharacteristic? _hardwareRevisionChar;
  BluetoothCharacteristic? _softwareRevisionChar;
  BluetoothCharacteristic? _manufacturerNameChar;

  final Map<String, StreamSubscription<List<int>>> _notifySubscriptions = {};
  final Map<String, Completer<List<int>>> _pendingRequests = {};
  final Map<String, List<List<int>>> _packetBuffers = {};
  final Map<String, List<List<int>>> _notifyPacketBuffers = {};
  final _disconnectController = StreamController<Mkgw3DisconnectEvent>.broadcast();
  final _wifiSearchResultController =
      StreamController<Mkgw3ParamResult>.broadcast();
  StreamSubscription<BluetoothConnectionState>? _connectionStateSubscription;
  Future<void> _requestChain = Future<void>.value();

  static const connectMaxAttempts = 5;
  static const connectRetryDelayMs = 200;
  static const connectTotalTimeout = Duration(seconds: 50);
  static const requestTimeout = Duration(seconds: 8);

  Stream<Mkgw3DisconnectEvent> get disconnectEvents =>
      _disconnectController.stream;

  Stream<Mkgw3ParamResult> get wifiSearchResultEvents =>
      _wifiSearchResultController.stream;

  BluetoothDevice? get device => _device;
  bool get isConnected => _device?.isConnected ?? false;

  Future<void> connectWithRetry(BluetoothDevice device) async {
    _device = device;
    final deadline = DateTime.now().add(connectTotalTimeout);
    Object? lastError;

    for (var attempt = 0; attempt < connectMaxAttempts; attempt++) {
      final remaining = deadline.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        throw TimeoutException(
          'Connection timed out after ${connectTotalTimeout.inSeconds}s',
        );
      }

      try {
        if (device.isConnected) {
          await device.disconnect();
        }
        await device.connect(timeout: remaining, autoConnect: false);
        if (Platform.isAndroid) {
          await device.requestMtu(247);
        }
        await _discoverServices(device);
        await _enableNotifications();
        await Future<void>.delayed(const Duration(milliseconds: 500));
        _listenConnectionState(device);
        _log('Connected to ${device.remoteId.str}');
        return;
      } catch (error) {
        lastError = error;
        _log('Connect attempt ${attempt + 1} failed: $error');
        if (attempt < connectMaxAttempts - 1) {
          await Future<void>.delayed(
            const Duration(milliseconds: connectRetryDelayMs),
          );
        }
      }
    }

    throw lastError ?? Exception('Connection failed');
  }

  Future<void> disconnect() async {
    await _clearSubscriptions();
    final device = _device;
    _device = null;
    if (device != null && device.isConnected) {
      await device.disconnect();
    }
    _log('Disconnected');
  }

  Future<bool> verifyPassword(String password) async {
    final characteristic =
        _requireCharacteristic(_passwordChar, 'password');
    final response = await _sendFrame(
      characteristic: characteristic,
      payload: Mkgw3ProtocolCodec.buildPasswordWrite(password),
      key: mkgw3PasswordVerifyCmd,
      matcher: Mkgw3ProtocolCodec.isPasswordSuccess,
    );
    return Mkgw3ProtocolCodec.isPasswordSuccess(response);
  }

  Future<Mkgw3ParamResult> readParam(int key, {bool long = false}) async {
    final characteristic = _requireCharacteristic(_paramsChar, 'params');
    final response = await _sendFrame(
      characteristic: characteristic,
      payload: Mkgw3ProtocolCodec.buildRead(key, long: long),
      key: key,
      expectLong: long,
    );
    final data = Mkgw3ProtocolCodec.extractPayload(response);
    return Mkgw3ParamResult(key: key, data: data, raw: response);
  }

  Future<bool> writeParam(
    int key,
    List<int> data, {
    bool long = false,
  }) async {
    if (long || Mkgw3ParamsKey.isLongKey(key)) {
      return writeLongParam(key, data);
    }
    final characteristic = _requireCharacteristic(_paramsChar, 'params');
    final response = await _sendFrame(
      characteristic: characteristic,
      payload: Mkgw3ProtocolCodec.buildWrite(key, data),
      key: key,
      matcher: (value) => Mkgw3ProtocolCodec.isWriteSuccess(value, key),
    );
    return Mkgw3ProtocolCodec.isWriteSuccess(response, key);
  }

  Future<bool> writeStringParam(int key, String value, {bool long = false}) {
    return writeParam(
      key,
      Mkgw3ProtocolCodec.stringBytes(value),
      long: long,
    );
  }

  Future<bool> writeU8(int key, int value) {
    return writeParam(key, Mkgw3ProtocolCodec.u8(value));
  }

  Future<bool> writeU16(int key, int value) {
    return writeParam(key, Mkgw3ProtocolCodec.u16(value));
  }

  Future<bool> writeU32(int key, int value) {
    return writeParam(key, Mkgw3ProtocolCodec.u32(value));
  }

  Future<bool> writeLongString(int key, String value) {
    return writeLongParam(key, Mkgw3ProtocolCodec.stringBytes(value));
  }

  Future<bool> writeLongParam(int key, List<int> data) async {
    final packets = Mkgw3ProtocolCodec.splitLongWrite(key: key, data: data);
    final characteristic = _requireCharacteristic(_paramsChar, 'params');
    for (final packet in packets) {
      final response = await _sendFrame(
        characteristic: characteristic,
        payload: packet,
        key: key,
        expectLong: true,
        matcher: (value) => Mkgw3ProtocolCodec.isLongWriteAck(value, key),
      );
      if (!Mkgw3ProtocolCodec.isLongWriteAck(response, key)) {
        return false;
      }
    }
    return true;
  }

  Future<String> readDeviceInfoString(
    BluetoothCharacteristic characteristic, {
    required String name,
  }) async {
    final value = await characteristic.read();
    _log('GATT read $name: ${_hex(value)}');
    return String.fromCharCodes(value.where((b) => b != 0)).trim();
  }

  Future<String> readModelNumber() => readDeviceInfoString(
        _requireCharacteristic(_modelNumberChar, 'model number'),
        name: 'modelNumber',
      );

  Future<String> readFirmwareRevision() => readDeviceInfoString(
        _requireCharacteristic(_firmwareRevisionChar, 'firmware revision'),
        name: 'firmwareRevision',
      );

  Future<String> readHardwareRevision() => readDeviceInfoString(
        _requireCharacteristic(_hardwareRevisionChar, 'hardware revision'),
        name: 'hardwareRevision',
      );

  Future<String> readSoftwareRevision() => readDeviceInfoString(
        _requireCharacteristic(_softwareRevisionChar, 'software revision'),
        name: 'softwareRevision',
      );

  Future<String> readManufacturerName() => readDeviceInfoString(
        _requireCharacteristic(_manufacturerNameChar, 'manufacturer name'),
        name: 'manufacturerName',
      );

  Future<void> _discoverServices(BluetoothDevice device) async {
    final services = await device.discoverServices();
    final deviceInfo =
        _findService(services, Mkgw3Uuids.deviceInfoService);
    final custom = _findService(services, Mkgw3Uuids.customService);

    if (deviceInfo == null) {
      throw Mkgw3BleException('Device Information Service (180A) not found');
    }
    if (custom == null) {
      throw Mkgw3BleException('Custom service (AA00) not found');
    }

    _modelNumberChar =
        _findCharacteristic(deviceInfo, Mkgw3Uuids.modelNumberChar);
    _firmwareRevisionChar =
        _findCharacteristic(deviceInfo, Mkgw3Uuids.firmwareRevisionChar);
    _hardwareRevisionChar =
        _findCharacteristic(deviceInfo, Mkgw3Uuids.hardwareRevisionChar);
    _softwareRevisionChar =
        _findCharacteristic(deviceInfo, Mkgw3Uuids.softwareRevisionChar);
    _manufacturerNameChar =
        _findCharacteristic(deviceInfo, Mkgw3Uuids.manufacturerNameChar);

    _passwordChar = _findCharacteristic(custom, Mkgw3Uuids.passwordChar);
    _disconnectChar = _findCharacteristic(custom, Mkgw3Uuids.disconnectChar);
    _paramsChar = _findCharacteristic(custom, Mkgw3Uuids.paramsChar);

    if (_passwordChar == null ||
        _disconnectChar == null ||
        _paramsChar == null) {
      throw Mkgw3BleException('Required AA00 characteristics not found');
    }
  }

  Future<void> _enableNotifications() async {
    await _subscribeCharacteristic(_passwordChar!, 'password');
    await _subscribeCharacteristic(_disconnectChar!, 'disconnect');
    await _subscribeCharacteristic(_paramsChar!, 'params');
  }

  Future<void> _subscribeCharacteristic(
    BluetoothCharacteristic characteristic,
    String channelKey,
  ) async {
    await characteristic.setNotifyValue(true);
    await _notifySubscriptions[channelKey]?.cancel();
    _notifySubscriptions[channelKey] = characteristic.onValueReceived.listen(
      (value) => _handleNotification(channelKey, value),
    );
  }

  void _handleNotification(String channelKey, List<int> value) {
    if (value.isEmpty) {
      return;
    }

    if (channelKey == 'disconnect') {
      _log('RX disconnect notify: ${_hex(value)}');
      final event = Mkgw3DisconnectEvent.fromNotificationBytes(value);
      if (event != null) {
        _disconnectController.add(event);
      }
      return;
    }

    if (value[0] == Mkgw3ProtocolCodec.headPacket) {
      final key = value.length >= 3 ? value[2] & 0xFF : -1;
      final flag = value.length >= 2 ? value[1] & 0xFF : -1;

      if (key == Mkgw3ParamsKey.wifiSearchResult.code) {
        final requestKey = _requestKey(key);
        if (flag == Mkgw3ProtocolCodec.flagNotify ||
            !_pendingRequests.containsKey(requestKey)) {
          _handleWifiSearchNotify(value);
          return;
        }
      }

      if (flag == Mkgw3ProtocolCodec.flagWrite) {
        _log('RX $channelKey write-ack: ${_hex(value)}');
        _completeRequest(_requestKey(key), value);
        return;
      }

      if (flag == Mkgw3ProtocolCodec.flagRead) {
        _log('RX $channelKey packet: ${_hex(value)}');
        final requestKey = _requestKey(key);
        _packetBuffers.putIfAbsent(requestKey, () => []).add(value);
        final packets = _packetBuffers[requestKey]!;
        final expectedCount = value.length >= 4 ? value[3] & 0xFF : 1;
        if (packets.length >= expectedCount) {
          final merged = Mkgw3ProtocolCodec.reassembleReadPackets(packets);
          _packetBuffers.remove(requestKey);
          _log('RX $channelKey merged: ${_hex(merged)}');
          _completeRequest(requestKey, merged);
        }
        return;
      }
    }

    _log('RX $channelKey: ${_hex(value)}');
    final requestKey = _requestKeyFromFrame(value);
    _completeRequest(requestKey, value);
  }

  void _handleWifiSearchNotify(List<int> value) {
    final key = value[2] & 0xFF;
    final notifyKey = 'notify-$key';
    _notifyPacketBuffers.putIfAbsent(notifyKey, () => []).add(value);
    final packets = _notifyPacketBuffers[notifyKey]!;
    final expectedCount = value[3] & 0xFF;
    if (packets.length < expectedCount) {
      return;
    }
    final merged = Mkgw3ProtocolCodec.reassembleNotifyPackets(packets);
    _notifyPacketBuffers.remove(notifyKey);
    _log('RX wifiSearchResult notify: ${_hex(merged)}');
    final data = merged.length > 5 ? merged.sublist(5) : const <int>[];
    _wifiSearchResultController.add(
      Mkgw3ParamResult(key: key, data: data, raw: merged),
    );
  }

  Future<List<int>> _sendFrame({
    required BluetoothCharacteristic characteristic,
    required List<int> payload,
    required int key,
    bool expectLong = false,
    bool Function(List<int> value)? matcher,
  }) {
    return _enqueueRequest(() async {
      final requestKey = _requestKey(key);
      final completer = Completer<List<int>>();
      _pendingRequests[requestKey] = completer;

      try {
        _log(
          'TX ${_channelName(characteristic)} key=0x${key.toRadixString(16)} '
          'frame=${_hex(payload)}',
        );
        await characteristic.write(
          payload,
          withoutResponse: _shouldWriteWithoutResponse(characteristic),
        );
        final response = await completer.future.timeout(
          requestTimeout,
          onTimeout: () {
            throw Mkgw3BleTimeoutException(requestKey);
          },
        );
        if (matcher != null && !matcher(response)) {
          throw Mkgw3BleException('Unexpected response for $requestKey');
        }
        if (!expectLong &&
            response.isNotEmpty &&
            response[0] == Mkgw3ProtocolCodec.headPacket) {
          throw Mkgw3BleException('Expected single-packet response for $requestKey');
        }
        return response;
      } finally {
        _pendingRequests.remove(requestKey);
        _packetBuffers.remove(requestKey);
      }
    });
  }

  Future<T> _enqueueRequest<T>(Future<T> Function() action) {
    final task = _requestChain.then((_) => action());
    _requestChain = task.then((_) {}, onError: (_) {});
    return task;
  }

  bool _shouldWriteWithoutResponse(BluetoothCharacteristic characteristic) {
    final properties = characteristic.properties;
    if (properties.write) {
      return false;
    }
    return properties.writeWithoutResponse;
  }

  void _completeRequest(String requestKey, List<int> value) {
    final completer = _pendingRequests[requestKey];
    if (completer != null && !completer.isCompleted) {
      completer.complete(value);
    }
  }

  BluetoothService? _findService(List<BluetoothService> services, String uuid) {
    final target = Guid(uuid);
    for (final service in services) {
      if (service.uuid == target) {
        return service;
      }
    }
    return null;
  }

  BluetoothCharacteristic? _findCharacteristic(
    BluetoothService service,
    String uuid,
  ) {
    final target = Guid(uuid);
    for (final characteristic in service.characteristics) {
      if (characteristic.uuid == target) {
        return characteristic;
      }
    }
    return null;
  }

  BluetoothCharacteristic _requireCharacteristic(
    BluetoothCharacteristic? characteristic,
    String name,
  ) {
    if (characteristic == null) {
      throw Mkgw3BleException('$name characteristic unavailable');
    }
    return characteristic;
  }

  String _channelName(BluetoothCharacteristic characteristic) {
    if (identical(characteristic, _passwordChar)) return 'password';
    if (identical(characteristic, _paramsChar)) return 'params';
    return characteristic.uuid.toString();
  }

  String _requestKey(int key) => key.toRadixString(16);

  String _requestKeyFromFrame(List<int> value) {
    if (value.length < 3) {
      return 'unknown';
    }
    return _requestKey(value[2] & 0xFF);
  }

  void _listenConnectionState(BluetoothDevice device) {
    _connectionStateSubscription?.cancel();
    _connectionStateSubscription = device.connectionState.listen((state) {
      if (state == BluetoothConnectionState.disconnected) {
        _disconnectController.add(Mkgw3DisconnectEvent.generic);
      }
    });
  }

  Future<void> _clearSubscriptions() async {
    await _connectionStateSubscription?.cancel();
    _connectionStateSubscription = null;
    for (final subscription in _notifySubscriptions.values) {
      await subscription.cancel();
    }
    _notifySubscriptions.clear();
    for (final completer in _pendingRequests.values) {
      if (!completer.isCompleted) {
        completer.completeError(Mkgw3BleException('Connection closed'));
      }
    }
    _pendingRequests.clear();
    _packetBuffers.clear();
    _notifyPacketBuffers.clear();
  }

  void _log(String message) {
    debugPrint('$_logTag $message');
  }

  String _hex(List<int> bytes) {
    return bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(' ');
  }
}

class Mkgw3BleException implements Exception {
  Mkgw3BleException(this.message);

  final String message;

  @override
  String toString() => 'Mkgw3BleException: $message';
}

class Mkgw3BleTimeoutException extends TimeoutException {
  Mkgw3BleTimeoutException(String requestKey)
      : super(requestKey, Mkgw3BleClient.requestTimeout);
}
