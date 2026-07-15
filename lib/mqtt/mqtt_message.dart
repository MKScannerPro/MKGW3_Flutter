import 'dart:convert';

/// Parsed MQTT envelope from gateway traffic.
class MqttIncomingMessage {
  const MqttIncomingMessage({
    required this.msgId,
    required this.mac,
    required this.data,
    this.resultCode,
    this.resultMsg,
    this.raw,
  });

  final int msgId;
  final String mac;
  final Map<String, dynamic> data;
  final int? resultCode;
  final String? resultMsg;
  final Map<String, dynamic>? raw;

  bool get isSuccess => resultCode == null || resultCode == 0;
}

/// Helpers for MKGW3 MQTT JSON envelopes.
class MqttMessage {
  MqttMessage._();

  static const String defaultModel = 'MKGW3';

  /// Builds `{"msg_id":...,"device_info":{"mac":"..."},"data":{...}}`.
  /// Gateway MAC in `device_info` must be lowercase (device rejects uppercase).
  static String buildEnvelope({
    required int msgId,
    required String mac,
    Map<String, dynamic>? data,
  }) {
    final envelope = <String, dynamic>{
      'msg_id': msgId,
      'device_info': {'mac': mac.toLowerCase().replaceAll(':', '')},
      'data': data ?? <String, dynamic>{},
    };
    return jsonEncode(envelope);
  }

  /// Default device-subscribe / APP-publish topic: `/{model}/{mac}/receive`.
  static String defaultReceiveTopic(String mac, {String model = defaultModel}) {
    return '/$model/${mac.toLowerCase().replaceAll(':', '')}/receive';
  }

  /// Default device-publish / APP-subscribe topic: `/{model}/{mac}/send`.
  static String defaultSendTopic(String mac, {String model = defaultModel}) {
    return '/$model/${mac.toLowerCase().replaceAll(':', '')}/send';
  }

  static MqttIncomingMessage? parse(String payload) {
    if (payload.trim().isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }

      final msgId = _readInt(decoded['msg_id']);
      if (msgId == null) {
        return null;
      }

      final deviceInfo = decoded['device_info'];
      final mac = deviceInfo is Map
          ? (deviceInfo['mac'] as String? ?? '')
          : '';

      final data = _readMap(decoded['data']);
      final resultCode = _readInt(data['result_code'] ?? decoded['result_code']);
      final resultMsg = _readString(data['result_msg'] ?? decoded['result_msg']);

      return MqttIncomingMessage(
        msgId: msgId,
        mac: mac,
        data: data,
        resultCode: resultCode,
        resultMsg: resultMsg,
        raw: decoded,
      );
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic> _readMap(Object? value) {
    if (value is Map<String, dynamic>) {
      return Map<String, dynamic>.from(value);
    }
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    if (value is List) {
      return {'items': value};
    }
    return <String, dynamic>{};
  }

  static int? _readInt(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is int) {
      return value;
    }
    return int.tryParse(value.toString());
  }

  static String? _readString(Object? value) {
    if (value == null) {
      return null;
    }
    return value.toString();
  }
}
