import 'dart:convert';

import '../mqtt/mqtt_config.dart';

/// Persisted gateway device mirrored from Android [MokoDeviceKgw3].
class GatewayDevice {
  GatewayDevice({
    this.id = 0,
    this.name = '',
    this.mac = '',
    this.mqttInfo = '',
    this.lwtEnable = 0,
    this.lwtTopic = '',
    this.topicPublish = '',
    this.topicSubscribe = '',
    this.isOnline = false,
    this.deviceType = 0,
    this.wifiRssi = 0,
    this.networkType = 0,
  });

  int id;
  String name;
  String mac;
  String mqttInfo;
  int lwtEnable;
  String lwtTopic;
  String topicPublish;
  String topicSubscribe;
  bool isOnline;
  int deviceType;
  int wifiRssi;
  int networkType;

  bool get isV2 => deviceType == 1;

  MqttConfig? get mqttConfig {
    if (mqttInfo.trim().isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(mqttInfo);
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

  GatewayDevice copyWith({
    int? id,
    String? name,
    String? mac,
    String? mqttInfo,
    int? lwtEnable,
    String? lwtTopic,
    String? topicPublish,
    String? topicSubscribe,
    bool? isOnline,
    int? deviceType,
    int? wifiRssi,
    int? networkType,
  }) {
    return GatewayDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      mac: mac ?? this.mac,
      mqttInfo: mqttInfo ?? this.mqttInfo,
      lwtEnable: lwtEnable ?? this.lwtEnable,
      lwtTopic: lwtTopic ?? this.lwtTopic,
      topicPublish: topicPublish ?? this.topicPublish,
      topicSubscribe: topicSubscribe ?? this.topicSubscribe,
      isOnline: isOnline ?? this.isOnline,
      deviceType: deviceType ?? this.deviceType,
      wifiRssi: wifiRssi ?? this.wifiRssi,
      networkType: networkType ?? this.networkType,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'mac': mac,
        'mqttInfo': mqttInfo,
        'lwtEnable': lwtEnable,
        'lwtTopic': lwtTopic,
        'topicPublish': topicPublish,
        'topicSubscribe': topicSubscribe,
        'isOnline': isOnline,
        'deviceType': deviceType,
        'wifiRssi': wifiRssi,
        'networkType': networkType,
      };

  factory GatewayDevice.fromJson(Map<String, dynamic> json) {
    return GatewayDevice(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      mac: json['mac'] as String? ?? '',
      mqttInfo: json['mqttInfo'] as String? ?? '',
      lwtEnable: json['lwtEnable'] as int? ?? 0,
      lwtTopic: json['lwtTopic'] as String? ?? '',
      topicPublish: json['topicPublish'] as String? ?? '',
      topicSubscribe: json['topicSubscribe'] as String? ?? '',
      isOnline: json['isOnline'] as bool? ?? false,
      deviceType: json['deviceType'] as int? ?? 0,
      wifiRssi: json['wifiRssi'] as int? ?? 0,
      networkType: json['networkType'] as int? ?? 0,
    );
  }
}
