import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/beacon_scan_item.dart';
import '../models/gateway_device.dart';
import '../mqtt/mqtt_client_service.dart';
import '../mqtt/mqtt_device_api.dart';
import '../mqtt/mqtt_message.dart';
import '../mqtt/mqtt_msg_id.dart';
import '../mqtt/mqtt_config.dart';
import '../storage/app_prefs.dart';
import '../storage/device_store.dart';

/// Application-level coordinator for persisted devices and MQTT traffic.
class AppController extends ChangeNotifier {
  AppController._({
    required AppPrefs appPrefs,
    required DeviceStore deviceStore,
    required MqttClientService mqttService,
  })  : _appPrefs = appPrefs,
        _deviceStore = deviceStore,
        _mqttService = mqttService;

  static AppController? _instance;

  static AppController get instance {
    final current = _instance;
    if (current == null) {
      throw StateError('AppController.init() must be called before use');
    }
    return current;
  }

  static Future<AppController> init({
    AppPrefs? appPrefs,
    DeviceStore? deviceStore,
    MqttClientService? mqttService,
  }) async {
    if (_instance != null) {
      return _instance!;
    }

    final controller = AppController._(
      appPrefs: appPrefs ?? await AppPrefs.create(),
      deviceStore: deviceStore ?? await DeviceStore.create(),
      mqttService: mqttService ?? MqttClientService.instance,
    );
    await controller._initialize();
    _instance = controller;
    return controller;
  }

  final AppPrefs _appPrefs;
  final DeviceStore _deviceStore;
  final MqttClientService _mqttService;

  MqttConfig? appMqttConfig;
  List<GatewayDevice> devices = [];
  MqttClientService get mqttService => _mqttService;

  StreamSubscription<MqttArrivedMessage>? _messageSub;
  StreamSubscription<void>? _connectedSub;
  final Map<String, Timer> _offlineTimers = {};
  int _lastScanResultMs = 0;

  final StreamController<MqttIncomingMessage> _mqttMessageController =
      StreamController<MqttIncomingMessage>.broadcast();
  final StreamController<BeaconScanEvent> _scanResultController =
      StreamController<BeaconScanEvent>.broadcast();

  late final MqttDeviceApi deviceApi = MqttDeviceApi(this);

  Stream<MqttIncomingMessage> get mqttMessages => _mqttMessageController.stream;

  Stream<BeaconScanEvent> get beaconScanResults => _scanResultController.stream;

  bool _initialized = false;

  Future<void> _initialize() async {
    if (_initialized) {
      return;
    }
    _initialized = true;

    appMqttConfig = _appPrefs.getMqttConfig();
    devices = _deviceStore.loadDevices();

    _messageSub = _mqttService.messageArrived.listen(_onMqttMessage);
    _connectedSub = _mqttService.onConnected.listen((_) {
      unawaited(_subscribeAllTopics());
    });

    if (appMqttConfig?.isConfigured == true) {
      try {
        await _mqttService.connect(appMqttConfig!);
        await _subscribeAllTopics();
      } catch (error) {
        debugPrint('[MKGW3 MQTT] initial connect failed: $error');
      }
    }

    notifyListeners();
  }

  String getDevicePassword() => _appPrefs.getDevicePassword();

  Future<void> saveDevicePassword(String password) async {
    await _appPrefs.setDevicePassword(password);
  }

  Future<void> saveAppMqttConfig(MqttConfig config) async {
    appMqttConfig = config;
    await _appPrefs.setMqttConfig(config);
    notifyListeners();
  }

  Future<void> reconnectMqtt() async {
    final config = appMqttConfig;
    if (config == null || !config.isConfigured) {
      return;
    }
    await _mqttService.connect(config);
    await _subscribeAllTopics();
    notifyListeners();
  }

  String downlinkTopic(GatewayDevice device) {
    final appTopic = appMqttConfig?.topicPublish.trim() ?? '';
    if (appTopic.isNotEmpty) {
      return appTopic;
    }
    if (device.topicSubscribe.trim().isNotEmpty) {
      return device.topicSubscribe;
    }
    return MqttMessage.defaultReceiveTopic(device.mac);
  }

  Future<void> publishToDevice(
    GatewayDevice device,
    int msgId,
    Map<String, dynamic> data,
  ) async {
    final topic = downlinkTopic(device);
    final qos = appMqttConfig?.qos ?? 0;
    await _mqttService.publish(
      topic,
      data,
      msgId,
      qos,
      mac: device.mac,
    );
  }

  /// Subscribe device uplink topics before exit-config wait (Android subscribeTopic).
  Future<void> subscribeProvisionTopics({
    required String topicPublish,
    required String lwtTopic,
    required bool lwtEnable,
  }) async {
    final config = appMqttConfig;
    if (config == null || !_mqttService.isConnected) {
      return;
    }
    // If APP has a global subscribe topic, device publish is already covered.
    if (config.topicSubscribe.trim().isNotEmpty) {
      return;
    }
    final qos = config.qos;
    final pub = topicPublish.trim();
    if (pub.isNotEmpty) {
      await _mqttService.subscribe(pub, qos);
    }
    final lwt = lwtTopic.trim();
    if (lwtEnable && lwt.isNotEmpty && lwt != pub) {
      await _mqttService.subscribe(lwt, qos);
    }
  }

  Future<GatewayDevice> addDevice(GatewayDevice device) async {
    if (device.topicPublish.trim().isEmpty) {
      device.topicPublish = MqttMessage.defaultSendTopic(device.mac);
    }
    if (device.topicSubscribe.trim().isEmpty) {
      device.topicSubscribe = MqttMessage.defaultReceiveTopic(device.mac);
    }
    final saved = await _deviceStore.addDevice(device);
    devices = _deviceStore.loadDevices();
    await _subscribeDeviceTopics(saved);
    notifyListeners();
    return saved;
  }

  Future<bool> removeDevice(String mac) async {
    final device = _findDevice(mac);
    if (device != null) {
      await _unsubscribeDeviceTopics(device);
    }
    _cancelOfflineTimer(mac);
    final removed = await _deviceStore.removeDevice(mac);
    if (removed) {
      devices = _deviceStore.loadDevices();
      notifyListeners();
    }
    return removed;
  }

  Future<bool> updateDevice(GatewayDevice device) async {
    final updated = await _deviceStore.updateDevice(device);
    if (!updated) {
      return false;
    }
    devices = _deviceStore.loadDevices();
    final latest = _findDevice(device.mac);
    if (latest != null) {
      await _subscribeDeviceTopics(latest);
    }
    notifyListeners();
    return true;
  }

  GatewayDevice? findDevice(String mac) => _findDevice(mac);

  Future<void> _subscribeAllTopics() async {
    final config = appMqttConfig;
    if (config == null || !_mqttService.isConnected) {
      return;
    }

    final appTopic = config.topicSubscribe.trim();
    if (appTopic.isNotEmpty) {
      await _mqttService.subscribe(appTopic, config.qos);
      return;
    }

    for (final device in devices) {
      await _subscribeDeviceTopics(device);
    }
  }

  Future<void> _subscribeDeviceTopics(GatewayDevice device) async {
    final config = appMqttConfig;
    if (config == null || !_mqttService.isConnected) {
      return;
    }
    if (config.topicSubscribe.trim().isNotEmpty) {
      return;
    }

    final publishTopic = device.topicPublish.trim().isNotEmpty
        ? device.topicPublish
        : MqttMessage.defaultSendTopic(device.mac);
    await _mqttService.subscribe(publishTopic, config.qos);

    if (device.lwtEnable == 1) {
      final lwtTopic = device.lwtTopic.trim();
      if (lwtTopic.isNotEmpty && lwtTopic != publishTopic) {
        await _mqttService.subscribe(lwtTopic, config.qos);
      }
    }
  }

  Future<void> _unsubscribeDeviceTopics(GatewayDevice device) async {
    if (!_mqttService.isConnected) {
      return;
    }
    final config = appMqttConfig;
    if (config?.topicSubscribe.trim().isNotEmpty == true) {
      return;
    }

    final publishTopic = device.topicPublish.trim();
    if (publishTopic.isNotEmpty) {
      await _mqttService.unsubscribe(publishTopic);
    }
    if (device.lwtEnable == 1 && device.lwtTopic.trim().isNotEmpty) {
      await _mqttService.unsubscribe(device.lwtTopic);
    }
  }

  void _onMqttMessage(MqttArrivedMessage event) {
    final parsed = MqttMessage.parse(event.payload);
    if (parsed == null || parsed.mac.isEmpty) {
      return;
    }

    if (!_mqttMessageController.isClosed) {
      _mqttMessageController.add(parsed);
    }

    if (parsed.msgId == MqttMsgId.NOTIFY_MSG_ID_BLE_SCAN_RESULT) {
      if (_isScanResultDebounced()) {
        return;
      }
      final items = parseScanResult(parsed);
      if (items.isNotEmpty && !_scanResultController.isClosed) {
        _scanResultController.add(BeaconScanEvent(mac: parsed.mac, items: items));
      }
    }

    final device = _findDevice(parsed.mac);
    if (device == null) {
      return;
    }

    if (parsed.msgId == MqttMsgId.NOTIFY_MSG_ID_OFFLINE ||
        parsed.msgId == MqttMsgId.NOTIFY_MSG_ID_BUTTON_RESET) {
      if (device.isOnline) {
        device.isOnline = false;
        _cancelOfflineTimer(device.mac);
        unawaited(_deviceStore.updateDevice(device));
        notifyListeners();
      }
      return;
    }

    if (parsed.msgId == MqttMsgId.NOTIFY_MSG_ID_NETWORKING_STATUS) {
      final wifiRssi = _readInt(parsed.data['wifi_rssi']);
      final networkType = _readInt(parsed.data['net_interface']);
      if (wifiRssi != null) {
        device.wifiRssi = wifiRssi;
      }
      if (networkType != null) {
        device.networkType = networkType;
      }
    }

    device.isOnline = true;
    _scheduleOfflineTimer(device);
    unawaited(_deviceStore.updateDevice(device));
    notifyListeners();
  }

  bool _isScanResultDebounced() {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastScanResultMs > 500) {
      _lastScanResultMs = now;
      return false;
    }
    return true;
  }

  void _scheduleOfflineTimer(GatewayDevice device) {
    _cancelOfflineTimer(device.mac);
    _offlineTimers[device.mac] = Timer(const Duration(seconds: 62), () {
      if (!device.isOnline) {
        return;
      }
      device.isOnline = false;
      unawaited(_deviceStore.updateDevice(device));
      notifyListeners();
    });
  }

  void _cancelOfflineTimer(String mac) {
    _offlineTimers.remove(mac)?.cancel();
  }

  GatewayDevice? _findDevice(String mac) {
    final normalized = mac.toLowerCase();
    for (final device in devices) {
      if (device.mac.toLowerCase() == normalized) {
        return device;
      }
    }
    return null;
  }

  int? _readInt(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is int) {
      return value;
    }
    return int.tryParse(value.toString());
  }

  List<BeaconScanItem> parseScanResult(MqttIncomingMessage message) {
    if (message.msgId != MqttMsgId.NOTIFY_MSG_ID_BLE_SCAN_RESULT) {
      return const [];
    }
    return BeaconScanItem.listFrom3070Data(message.raw?['data'] ?? message.data);
  }

  @override
  void dispose() {
    _messageSub?.cancel();
    _connectedSub?.cancel();
    for (final timer in _offlineTimers.values) {
      timer.cancel();
    }
    _offlineTimers.clear();
    _mqttMessageController.close();
    _scanResultController.close();
    super.dispose();
  }
}

/// BLE scan report (3070) for a specific gateway.
class BeaconScanEvent {
  const BeaconScanEvent({required this.mac, required this.items});

  final String mac;
  final List<BeaconScanItem> items;
}
