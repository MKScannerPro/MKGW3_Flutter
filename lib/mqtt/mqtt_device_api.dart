import 'dart:async';

import '../models/gateway_device.dart';
import '../services/app_controller.dart';
import 'mqtt_client_service.dart';
import 'mqtt_message.dart';

/// Request-response MQTT helper for remote gateway configuration.
class MqttDeviceApi {
  MqttDeviceApi(this._controller);

  final AppController _controller;

  static const defaultTimeout = Duration(seconds: 30);

  Future<Map<String, dynamic>?> read(
    GatewayDevice device,
    int readMsgId, {
    Duration timeout = defaultTimeout,
    Map<String, dynamic> data = const {},
  }) async {
    final response = await _waitForMessage(
      device,
      readMsgId,
      timeout: timeout,
      publish: () => _controller.publishToDevice(device, readMsgId, data),
    );
    if (response == null) {
      return null;
    }
    return Map<String, dynamic>.from(response.data);
  }

  Future<bool> config(
    GatewayDevice device,
    int configMsgId,
    Map<String, dynamic> data, {
    Duration timeout = defaultTimeout,
  }) async {
    final response = await _waitForMessage(
      device,
      configMsgId,
      timeout: timeout,
      publish: () => _controller.publishToDevice(device, configMsgId, data),
    );
    if (response == null) {
      throw StateError('Set up failed');
    }
    if (!response.isSuccess) {
      final msg = response.resultMsg?.trim();
      throw StateError(
        (msg != null && msg.isNotEmpty) ? msg : 'Set up failed',
      );
    }
    return true;
  }

  Future<MqttIncomingMessage?> waitFor(
    GatewayDevice device,
    int expectedMsgId, {
    Duration timeout = defaultTimeout,
  }) {
    return _waitForMessage(device, expectedMsgId, timeout: timeout);
  }

  Future<MqttIncomingMessage?> waitForAny(
    GatewayDevice device,
    Set<int> expectedMsgIds, {
    Duration timeout = defaultTimeout,
  }) async {
    final completer = Completer<MqttIncomingMessage?>();
    late final StreamSubscription<MqttArrivedMessage> sub;
    late final Timer timer;

    void complete(MqttIncomingMessage? message) {
      if (completer.isCompleted) {
        return;
      }
      timer.cancel();
      sub.cancel();
      completer.complete(message);
    }

    sub = _controller.mqttService.messageArrived.listen((event) {
      final parsed = MqttMessage.parse(event.payload);
      if (parsed == null) {
        return;
      }
      if (parsed.mac.toLowerCase() != device.mac.toLowerCase()) {
        return;
      }
      if (expectedMsgIds.contains(parsed.msgId)) {
        complete(parsed);
      }
    });

    timer = Timer(timeout, () => complete(null));
    return completer.future;
  }

  Future<MqttIncomingMessage?> _waitForMessage(
    GatewayDevice device,
    int expectedMsgId, {
    required Duration timeout,
    Future<void> Function()? publish,
  }) async {
    final completer = Completer<MqttIncomingMessage?>();
    late final StreamSubscription<MqttArrivedMessage> sub;
    late final Timer timer;

    void complete(MqttIncomingMessage? message) {
      if (completer.isCompleted) {
        return;
      }
      timer.cancel();
      sub.cancel();
      completer.complete(message);
    }

    sub = _controller.mqttService.messageArrived.listen((event) {
      final parsed = MqttMessage.parse(event.payload);
      if (parsed == null) {
        return;
      }
      if (parsed.mac.toLowerCase() != device.mac.toLowerCase()) {
        return;
      }
      if (parsed.msgId == expectedMsgId) {
        complete(parsed);
      }
    });

    timer = Timer(timeout, () => complete(null));

    if (publish != null) {
      await publish();
    }

    return completer.future;
  }
}

int readInt(Object? value, {int defaultValue = 0}) {
  if (value == null) {
    return defaultValue;
  }
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value.toString()) ??
      double.tryParse(value.toString())?.toInt() ??
      defaultValue;
}

double readDouble(Object? value, {double defaultValue = 0}) {
  if (value == null) {
    return defaultValue;
  }
  if (value is double) {
    return value;
  }
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value.toString()) ?? defaultValue;
}

String readString(Object? value, {String defaultValue = ''}) {
  if (value == null) {
    return defaultValue;
  }
  return value.toString();
}

List<String> readStringList(Object? value) {
  if (value is List) {
    return value.map((item) => item.toString()).toList();
  }
  return const [];
}
