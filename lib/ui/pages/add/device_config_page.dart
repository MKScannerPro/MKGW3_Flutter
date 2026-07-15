import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mkgw3_flutter/ble/mkgw3.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_config.dart';
import '../../../mqtt/mqtt_message.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../../services/app_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ble_loading_overlay.dart';
import '../../widgets/common_confirm_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../home_page.dart';
import 'adv_settings_page.dart';
import 'ble_param_utils.dart';
import 'device_info_ble_page.dart';
import 'ibeacon_adv_page.dart';
import 'modify_name_page.dart';
import 'mqtt_settings_page.dart';
import 'network_settings_v1_page.dart';
import 'network_settings_v2_page.dart';
import 'ntp_settings_page.dart';
import 'provision_common.dart';
import 'scan_and_upload_page.dart';
import 'scanner_filter_page.dart';

class DeviceConfigPage extends StatefulWidget {
  const DeviceConfigPage({
    super.key,
    required this.session,
    required this.isFirstConfig,
    required this.deviceType,
  });

  final Mkgw3DeviceSession session;
  final bool isFirstConfig;
  final int deviceType;

  bool get isV2 => deviceType == 1;

  @override
  State<DeviceConfigPage> createState() => _DeviceConfigPageState();
}

class _DeviceConfigPageState extends State<DeviceConfigPage>
    with ProvisionDisconnectMixin<DeviceConfigPage> {
  bool mqttConfigured = false;
  bool networkConfigured = false;
  int networkType = 0;
  MqttConfig? deviceMqttConfig;
  bool _exiting = false;

  @override
  Mkgw3DeviceSession get provisionSession => widget.session;

  @override
  bool get ignoreProvisionDisconnect => _exiting;

  Future<void> _openNetworkSettings() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      AppTheme.slidePageRoute(
        widget.isV2
            ? NetworkSettingsV2Page(
                session: widget.session,
                isFirstConfig: widget.isFirstConfig,
              )
            : NetworkSettingsV1Page(session: widget.session),
      ),
    );
    if (result?['success'] == true) {
      setState(() {
        networkConfigured = true;
        networkType = result?['networkType'] as int? ?? networkType;
      });
    }
  }

  Future<void> _openMqttSettings() async {
    final mac = widget.session.deviceInfo.mac;
    final result = await Navigator.of(context).push<MqttConfig>(
      AppTheme.slidePageRoute(
        MqttSettingsPage(
          session: widget.session,
          deviceMac: mac,
        ),
      ),
    );
    if (result != null) {
      setState(() {
        mqttConfigured = true;
        deviceMqttConfig = result;
      });
    }
  }

  Future<void> _exitConfigMode() async {
    if (!mqttConfigured || !networkConfigured) {
      showProvisionSnack(
        context,
        'Please configure network and MQTT settings first!',
      );
      return;
    }

    final mqttConnected = AppController.instance.mqttService.isConnected;
    if (!mqttConnected) {
      final proceed = await showCommonConfirmDialog(
        context: context,
        message:
            'APP connects to the MQTT broker failed. Continue to send configurations to gateway?',
        confirmText: 'YES',
        cancelText: 'NO',
        actionColor: AppTheme.titleBarColor,
      );
      if (!proceed) return;
    } else if (!widget.isFirstConfig) {
      final proceed = await showCommonConfirmDialog(
        context: context,
        message:
            'New settings are applying to device. Device is connecting to network and MQTT.',
        confirmText: 'OK',
        showCancel: false,
        actionColor: AppTheme.titleBarColor,
      );
      if (!proceed) return;
    }

    setState(() => _exiting = true);
    showBleLoading(context);

    Completer<void>? networkingCompleter;
    StreamSubscription? networkingSub;

    try {
      // Refresh WiFi MAC while BLE is still up (MQTT identity / 3004 mac).
      final config = await _refreshStaMac();

      // Listen + subscribe BEFORE exit so early 3004 is not missed.
      if (widget.isFirstConfig && mqttConnected && config != null) {
        await AppController.instance.subscribeProvisionTopics(
          topicPublish: config.topicPublish,
          lwtTopic: config.lwtTopic,
          lwtEnable: config.lwtEnable,
        );
        networkingCompleter = Completer<void>();
        networkingSub = _listenNetworkingStatus(
          networkingCompleter,
          config.staMac ?? widget.session.deviceInfo.mac,
        );
      }

      final success = await widget.session.exitConfigMode();
      if (!success) {
        throw Mkgw3BleException('Exit config mode failed');
      }

      if (networkingCompleter != null) {
        try {
          await networkingCompleter.future.timeout(
            const Duration(seconds: 90),
          );
        } on TimeoutException {
          if (!mounted) return;
          forceHideBleLoading();
          await showCommonConfirmDialog(
            context: context,
            message:
                'The APP is unable to subscribe messages from the gateway. Continue anyway?',
            confirmText: 'OK',
            showCancel: false,
            actionColor: AppTheme.titleBarColor,
          );
          if (mounted) {
            showBleLoading(context);
          }
        }
      }

      final device = await _persistDevice();
      forceHideBleLoading();
      if (!mounted || device == null) return;

      if (widget.isFirstConfig) {
        Navigator.of(context).pushAndRemoveUntil(
          AppTheme.slidePageRoute(ModifyNamePage(device: device)),
          (route) => false,
        );
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          AppTheme.slidePageRoute(const HomePage()),
          (route) => false,
        );
      }
    } on Mkgw3BleException catch (e) {
      forceHideBleLoading();
      if (mounted) {
        showProvisionSnack(context, e.message);
        setState(() => _exiting = false);
      }
    } catch (e) {
      forceHideBleLoading();
      if (mounted) {
        showProvisionSnack(context, 'Setup failed: $e');
        setState(() => _exiting = false);
      }
    } finally {
      await networkingSub?.cancel();
    }
  }

  Future<MqttConfig?> _refreshStaMac() async {
    final config = deviceMqttConfig;
    if (config == null) {
      return null;
    }
    try {
      final wifiMac = bytesToMacHex(
        (await widget.session.readWifiMac()).data,
      );
      if (wifiMac.isEmpty) {
        return config;
      }
      config.staMac = wifiMac;
      final bleHex = normalizeMacHex(widget.session.deviceInfo.mac);
      var topicsFixed = false;
      if (config.topicPublish.isEmpty ||
          (bleHex.isNotEmpty &&
              config.topicPublish.toLowerCase().contains(bleHex))) {
        config.topicPublish = MqttMessage.defaultSendTopic(wifiMac);
        topicsFixed = true;
      }
      if (config.topicSubscribe.isEmpty ||
          (bleHex.isNotEmpty &&
              config.topicSubscribe.toLowerCase().contains(bleHex))) {
        config.topicSubscribe = MqttMessage.defaultReceiveTopic(wifiMac);
        topicsFixed = true;
      }
      // Push corrected topics to device before it leaves config mode.
      if (topicsFixed) {
        await widget.session.setMqttPublishTopic(config.topicPublish);
        await widget.session.setMqttSubscribeTopic(config.topicSubscribe);
        if (config.lwtEnable && config.lwtTopic.trim().isNotEmpty) {
          final lwt = config.lwtTopic;
          if (bleHex.isNotEmpty && lwt.toLowerCase().contains(bleHex)) {
            config.lwtTopic = config.topicPublish;
            await widget.session.setMqttLwtTopic(config.lwtTopic);
          }
        }
      }
      deviceMqttConfig = config;
    } catch (_) {
      // Keep existing staMac if WiFi MAC read fails.
    }
    return deviceMqttConfig;
  }

  StreamSubscription _listenNetworkingStatus(
    Completer<void> completer,
    String targetMacRaw,
  ) {
    final targetMac = normalizeMacHex(targetMacRaw);
    return AppController.instance.mqttService.messageArrived.listen((event) {
      final parsed = MqttMessage.parse(event.payload);
      if (parsed == null) {
        return;
      }
      if (parsed.msgId != MqttMsgId.NOTIFY_MSG_ID_NETWORKING_STATUS) {
        return;
      }
      final msgMac = normalizeMacHex(parsed.mac);
      if (targetMac.isNotEmpty && msgMac != targetMac) {
        return;
      }
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
  }

  Future<GatewayDevice?> _persistDevice() async {
    final config = deviceMqttConfig;
    if (config == null) {
      return null;
    }

    final macHex = normalizeMacHex(
      config.staMac ?? widget.session.deviceInfo.mac,
    );
    final mac = macHex.toUpperCase();
    final device = GatewayDevice(
      name: config.deviceName ?? widget.session.deviceInfo.name,
      mac: mac,
      mqttInfo: jsonEncode(config.toJson()),
      lwtEnable: config.lwtEnable ? 1 : 0,
      lwtTopic: config.lwtTopic,
      topicPublish: config.topicPublish.isNotEmpty
          ? config.topicPublish
          : MqttMessage.defaultSendTopic(macHex),
      topicSubscribe: config.topicSubscribe.isNotEmpty
          ? config.topicSubscribe
          : MqttMessage.defaultReceiveTopic(macHex),
      deviceType: widget.deviceType,
      networkType: networkType,
      isOnline: true,
    );

    final saved = await AppController.instance.addDevice(device);
    try {
      await widget.session.disconnect();
    } catch (_) {}
    return saved;
  }

  @override
  Widget build(BuildContext context) {
    final isV2 = widget.isV2;
    return DetailScaffold(
      title: 'Device Config',
      onBack: () async {
        await widget.session.disconnect();
        if (mounted) Navigator.of(context).pop();
      },
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: Column(
              children: [
                SettingsNavRow(
                  title: 'Network Settings',
                  trailing: networkConfigured ? 'Done' : null,
                  onTap: _openNetworkSettings,
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'MQTT Settings',
                  trailing: mqttConfigured ? 'Done' : null,
                  onTap: _openMqttSettings,
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'NTP Settings',
                  onTap: () => Navigator.of(context).push(
                    AppTheme.slidePageRoute(
                      NtpSettingsPage(session: widget.session),
                    ),
                  ),
                ),
                if (!isV2) ...[
                  const SettingsDivider(),
                  SettingsNavRow(
                    title: 'Scanner Filter',
                    onTap: () => Navigator.of(context).push(
                      AppTheme.slidePageRoute(
                        ScannerFilterPage(session: widget.session),
                      ),
                    ),
                  ),
                  const SettingsDivider(),
                  SettingsNavRow(
                    title: 'Advertise iBeacon',
                    onTap: () => Navigator.of(context).push(
                      AppTheme.slidePageRoute(
                        IBeaconAdvPage(session: widget.session),
                      ),
                    ),
                  ),
                ],
                if (isV2) ...[
                  const SettingsDivider(),
                  SettingsNavRow(
                    title: 'Scan & Upload',
                    onTap: () => Navigator.of(context).push(
                      AppTheme.slidePageRoute(
                        ScanAndUploadPage(session: widget.session),
                      ),
                    ),
                  ),
                  const SettingsDivider(),
                  SettingsNavRow(
                    title: 'Adv Settings',
                    onTap: () => Navigator.of(context).push(
                      AppTheme.slidePageRoute(
                        AdvSettingsPage(session: widget.session),
                      ),
                    ),
                  ),
                ],
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'Device Info',
                  onTap: () => Navigator.of(context).push(
                    AppTheme.slidePageRoute(
                      DeviceInfoBlePage(
                        session: widget.session,
                        deviceType: widget.deviceType,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.titleBarColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _exiting ? null : _exitConfigMode,
              child: Text(_exiting ? 'Applying...' : 'Exit Config Mode'),
            ),
          ),
        ],
      ),
    );
  }
}
