import 'dart:async';
import 'dart:io';

import 'package:mqtt_client/mqtt_client.dart' as mqtt_lib;
import 'package:mqtt_client/mqtt_server_client.dart';

import 'mqtt_config.dart';
import 'mqtt_message.dart' as mkgw_mqtt;

class MqttArrivedMessage {
  const MqttArrivedMessage({
    required this.topic,
    required this.payload,
  });

  final String topic;
  final String payload;
}

/// Singleton MQTT client wrapper for MKGW3 gateways.
class MqttClientService {
  MqttClientService._();

  static final MqttClientService instance = MqttClientService._();

  static const String _logTag = '[MKGW3 MQTT]';

  MqttServerClient? _client;
  MqttConfig? _config;
  StreamSubscription<List<mqtt_lib.MqttReceivedMessage<mqtt_lib.MqttMessage>>>?
      _updatesSub;
  final Set<String> _subscribedTopics = <String>{};

  final StreamController<mqtt_lib.MqttConnectionState>
      _connectionStateController =
      StreamController<mqtt_lib.MqttConnectionState>.broadcast();
  final StreamController<MqttArrivedMessage> _messageArrivedController =
      StreamController<MqttArrivedMessage>.broadcast();
  final StreamController<void> _connectedController =
      StreamController<void>.broadcast();

  Stream<mqtt_lib.MqttConnectionState> get connectionState =>
      _connectionStateController.stream;

  Stream<MqttArrivedMessage> get messageArrived =>
      _messageArrivedController.stream;

  Stream<void> get onConnected => _connectedController.stream;

  mqtt_lib.MqttConnectionState get currentState =>
      _client?.connectionStatus?.state ??
      mqtt_lib.MqttConnectionState.disconnected;

  bool get isConnected =>
      currentState == mqtt_lib.MqttConnectionState.connected;

  MqttConfig? get config => _config;

  void _log(String message) {
    // ignore: avoid_print
    print('$_logTag $message');
  }

  Future<void> connect(MqttConfig config) async {
    await disconnect();
    _config = config;

    if (!config.isConfigured) {
      _log('connect skipped: host is empty');
      _emitConnectionState(mqtt_lib.MqttConnectionState.disconnected);
      return;
    }

    final clientId = config.clientId.trim().isEmpty
        ? 'mkgw3_flutter_${DateTime.now().millisecondsSinceEpoch}'
        : config.clientId;

    _client = MqttServerClient.withPort(
      config.host.trim(),
      clientId,
      config.portInt,
    );
    final client = _client!;
    client.logging(on: false);
    client.autoReconnect = false;
    client.keepAlivePeriod = config.keepAlive;
    // Give iOS cellular/Wi-Fi enough time; default is too short for some carriers.
    client.connectTimeoutPeriod = 15000;
    client.onConnected = _handleConnected;
    client.onDisconnected = _handleDisconnected;
    client.onAutoReconnect = () => _log('auto reconnect requested');
    client.onAutoReconnected = () => _log('auto reconnected');
    client.pongCallback = () {};

    _configureSecurity(client, config);
    client.connectionMessage = _buildConnectMessage(config, clientId);

    _emitConnectionState(mqtt_lib.MqttConnectionState.connecting);
    _log(
      'connecting ${config.connectMode == 0 ? 'tcp' : 'ssl'}://${config.host}:${config.portInt}',
    );

    try {
      final username = config.username.trim();
      final password = config.password;
      final status = username.isEmpty
          ? await client.connect()
          : await client.connect(username, password);
      if (status?.state != mqtt_lib.MqttConnectionState.connected) {
        throw StateError(
          status?.returnCode?.toString() ?? 'connection failed',
        );
      }
      _listenForMessages(client);
      _emitConnectionState(mqtt_lib.MqttConnectionState.connected);
      _connectedController.add(null);
      _log('connected');
    } catch (error, stackTrace) {
      _log('connect failed: $error');
      _log(stackTrace.toString());
      _emitConnectionState(mqtt_lib.MqttConnectionState.disconnected);
      rethrow;
    }
  }

  mqtt_lib.MqttConnectMessage _buildConnectMessage(
    MqttConfig config,
    String clientId,
  ) {
    var message = mqtt_lib.MqttConnectMessage().withClientIdentifier(clientId);

    if (config.cleanSession) {
      message = message.startClean();
    }

    if (config.lwtEnable && config.lwtTopic.trim().isNotEmpty) {
      message = message
          .withWillTopic(config.lwtTopic.trim())
          .withWillMessage(config.lwtPayload)
          .withWillQos(_mqttQos(config.lwtQos));
      if (config.lwtRetain) {
        message = message.withWillRetain();
      }
    }

    return message;
  }

  void _configureSecurity(MqttServerClient client, MqttConfig config) {
    if (config.connectMode == 0) {
      client.secure = false;
      return;
    }

    client.secure = true;
    final context = SecurityContext(withTrustedRoots: false);

    if (config.connectMode == 1) {
      client.securityContext = context;
      client.onBadCertificate = (_) {
        _log('accepting server certificate (connectMode 1)');
        return true;
      };
      return;
    }

    if (config.caPath.trim().isNotEmpty) {
      context.setTrustedCertificates(config.caPath.trim());
    }

    if (config.connectMode >= 3) {
      if (config.clientCertPath.trim().isNotEmpty) {
        context.useCertificateChain(config.clientCertPath.trim());
      }
      if (config.clientKeyPath.trim().isNotEmpty) {
        context.usePrivateKey(config.clientKeyPath.trim());
      }
    }

    client.securityContext = context;
    if (config.connectMode == 2 && config.caPath.trim().isEmpty) {
      client.onBadCertificate = (_) {
        _log('accepting server certificate (connectMode 2 without CA file)');
        return true;
      };
    }
  }

  void _listenForMessages(MqttServerClient client) {
    _updatesSub?.cancel();
    if (client.updates == null) {
      return;
    }
    _updatesSub = client.updates!.listen((events) {
      for (final event in events) {
        final topic = event.topic;
        final mqttMessage = event.payload;
        if (mqttMessage is! mqtt_lib.MqttPublishMessage) {
          continue;
        }
        final payload = mqtt_lib.MqttPublishPayload.bytesToStringAsString(
          mqttMessage.payload.message,
        );
        _log('message arrived topic=$topic payload=$payload');
        _messageArrivedController.add(
          MqttArrivedMessage(topic: topic, payload: payload),
        );
      }
    });
  }

  Future<void> subscribe(String topic, int qos) async {
    final normalized = topic.trim();
    if (normalized.isEmpty) {
      return;
    }
    final client = _client;
    if (client == null || !isConnected) {
      throw StateError('MQTT client is not connected');
    }
    if (_subscribedTopics.contains(normalized)) {
      return;
    }
    client.subscribe(normalized, _mqttQos(qos));
    _subscribedTopics.add(normalized);
    _log('subscribed $normalized qos=$qos');
  }

  Future<void> unsubscribe(String topic) async {
    final normalized = topic.trim();
    if (normalized.isEmpty) {
      return;
    }
    final client = _client;
    if (client == null || !isConnected) {
      _subscribedTopics.remove(normalized);
      return;
    }
    client.unsubscribe(normalized);
    _subscribedTopics.remove(normalized);
    _log('unsubscribed $normalized');
  }

  Future<void> publish(
    String topic,
    Map<String, dynamic> message,
    int msgId,
    int qos, {
    required String mac,
  }) async {
    final normalized = topic.trim();
    if (normalized.isEmpty) {
      throw ArgumentError('topic cannot be empty');
    }
    final client = _client;
    if (client == null || !isConnected) {
      throw StateError('MQTT client is not connected');
    }

    final payload = mkgw_mqtt.MqttMessage.buildEnvelope(
      msgId: msgId,
      mac: mac,
      data: message,
    );
    final builder = mqtt_lib.MqttClientPayloadBuilder()..addString(payload);
    client.publishMessage(normalized, _mqttQos(qos), builder.payload!);
    _log('published topic=$normalized msgId=$msgId payload=$payload');
  }

  Future<void> disconnect() async {
    await _updatesSub?.cancel();
    _updatesSub = null;
    _subscribedTopics.clear();
    final client = _client;
    _client = null;
    if (client != null) {
      try {
        client.disconnect();
      } catch (error) {
        _log('disconnect error: $error');
      }
    }
    _emitConnectionState(mqtt_lib.MqttConnectionState.disconnected);
  }

  void _handleConnected() {
    _emitConnectionState(mqtt_lib.MqttConnectionState.connected);
    _connectedController.add(null);
    _log('onConnected callback');
  }

  void _handleDisconnected() {
    _emitConnectionState(mqtt_lib.MqttConnectionState.disconnected);
    _log('onDisconnected callback');
  }

  void _emitConnectionState(mqtt_lib.MqttConnectionState state) {
    if (!_connectionStateController.isClosed) {
      _connectionStateController.add(state);
    }
  }

  mqtt_lib.MqttQos _mqttQos(int qos) {
    switch (qos) {
      case 1:
        return mqtt_lib.MqttQos.atLeastOnce;
      case 2:
        return mqtt_lib.MqttQos.exactlyOnce;
      case 0:
      default:
        return mqtt_lib.MqttQos.atMostOnce;
    }
  }
}
