/// MQTT broker settings mirrored from Android [MQTTConfigKgw3].
class MqttConfig {
  MqttConfig({
    this.host = '',
    this.port = '',
    this.cleanSession = true,
    this.connectMode = 0,
    this.qos = 0,
    this.keepAlive = 60,
    this.clientId = '',
    this.username = '',
    this.password = '',
    this.caPath = '',
    this.clientKeyPath = '',
    this.clientCertPath = '',
    this.topicSubscribe = '',
    this.topicPublish = '',
    this.lwtEnable = true,
    this.lwtRetain = false,
    this.lwtQos = 1,
    this.lwtTopic = '',
    this.lwtPayload = '',
    this.deviceName,
    this.staMac,
  });

  String host;
  String port;
  bool cleanSession;
  int connectMode;
  int qos;
  int keepAlive;
  String clientId;
  String username;
  String password;
  String caPath;
  String clientKeyPath;
  String clientCertPath;
  String topicSubscribe;
  String topicPublish;
  bool lwtEnable;
  bool lwtRetain;
  int lwtQos;
  String lwtTopic;
  String lwtPayload;
  String? deviceName;
  String? staMac;

  int get portInt {
    final parsed = int.tryParse(port);
    if (parsed != null && parsed > 0) {
      return parsed;
    }
    return connectMode > 0 ? 8883 : 1883;
  }

  bool get isConfigured => host.trim().isNotEmpty;

  MqttConfig copyWith({
    String? host,
    String? port,
    bool? cleanSession,
    int? connectMode,
    int? qos,
    int? keepAlive,
    String? clientId,
    String? username,
    String? password,
    String? caPath,
    String? clientKeyPath,
    String? clientCertPath,
    String? topicSubscribe,
    String? topicPublish,
    bool? lwtEnable,
    bool? lwtRetain,
    int? lwtQos,
    String? lwtTopic,
    String? lwtPayload,
    String? deviceName,
    String? staMac,
  }) {
    return MqttConfig(
      host: host ?? this.host,
      port: port ?? this.port,
      cleanSession: cleanSession ?? this.cleanSession,
      connectMode: connectMode ?? this.connectMode,
      qos: qos ?? this.qos,
      keepAlive: keepAlive ?? this.keepAlive,
      clientId: clientId ?? this.clientId,
      username: username ?? this.username,
      password: password ?? this.password,
      caPath: caPath ?? this.caPath,
      clientKeyPath: clientKeyPath ?? this.clientKeyPath,
      clientCertPath: clientCertPath ?? this.clientCertPath,
      topicSubscribe: topicSubscribe ?? this.topicSubscribe,
      topicPublish: topicPublish ?? this.topicPublish,
      lwtEnable: lwtEnable ?? this.lwtEnable,
      lwtRetain: lwtRetain ?? this.lwtRetain,
      lwtQos: lwtQos ?? this.lwtQos,
      lwtTopic: lwtTopic ?? this.lwtTopic,
      lwtPayload: lwtPayload ?? this.lwtPayload,
      deviceName: deviceName ?? this.deviceName,
      staMac: staMac ?? this.staMac,
    );
  }

  Map<String, dynamic> toJson() => {
        'host': host,
        'port': port,
        'cleanSession': cleanSession,
        'connectMode': connectMode,
        'qos': qos,
        'keepAlive': keepAlive,
        'clientId': clientId,
        'username': username,
        'password': password,
        'caPath': caPath,
        'clientKeyPath': clientKeyPath,
        'clientCertPath': clientCertPath,
        'topicSubscribe': topicSubscribe,
        'topicPublish': topicPublish,
        'lwtEnable': lwtEnable,
        'lwtRetain': lwtRetain,
        'lwtQos': lwtQos,
        'lwtTopic': lwtTopic,
        'lwtPayload': lwtPayload,
        'deviceName': deviceName,
        'staMac': staMac,
      };

  factory MqttConfig.fromJson(Map<String, dynamic> json) {
    return MqttConfig(
      host: json['host'] as String? ?? '',
      port: _readString(json['port']),
      cleanSession: json['cleanSession'] as bool? ?? true,
      connectMode: _readInt(json['connectMode'], defaultValue: 0),
      qos: _readInt(json['qos'], defaultValue: 0),
      keepAlive: _readInt(json['keepAlive'], defaultValue: 60),
      clientId: json['clientId'] as String? ?? '',
      username: json['username'] as String? ?? '',
      password: json['password'] as String? ?? '',
      caPath: json['caPath'] as String? ?? '',
      clientKeyPath: json['clientKeyPath'] as String? ?? '',
      clientCertPath: json['clientCertPath'] as String? ?? '',
      topicSubscribe: json['topicSubscribe'] as String? ?? '',
      topicPublish: json['topicPublish'] as String? ?? '',
      lwtEnable: json['lwtEnable'] as bool? ?? true,
      lwtRetain: json['lwtRetain'] as bool? ?? false,
      lwtQos: _readInt(json['lwtQos'], defaultValue: 1),
      lwtTopic: json['lwtTopic'] as String? ?? '',
      lwtPayload: json['lwtPayload'] as String? ?? '',
      deviceName: json['deviceName'] as String?,
      staMac: json['staMac'] as String?,
    );
  }

  static String _readString(Object? value) {
    if (value == null) {
      return '';
    }
    return value.toString();
  }

  static int _readInt(Object? value, {required int defaultValue}) {
    if (value == null) {
      return defaultValue;
    }
    if (value is int) {
      return value;
    }
    return int.tryParse(value.toString()) ?? defaultValue;
  }
}
