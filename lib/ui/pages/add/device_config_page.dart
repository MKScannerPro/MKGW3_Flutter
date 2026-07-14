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
import '../../widgets/common_confirm_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../home_page.dart';
import 'adv_settings_page.dart';
import 'device_info_ble_page.dart';
import 'ibeacon_adv_page.dart';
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
    try {
      await runProvisionTask(context, () async {
        final success = await widget.session.exitConfigMode();
        if (!success) {
          throw Mkgw3BleException('Exit config mode failed');
        }

        if (widget.isFirstConfig && mqttConnected) {
          await _waitForNetworkingNotify();
        }

        await _saveDeviceAndGoHome();
      });
    } on Mkgw3BleException catch (e) {
      showProvisionSnack(context, e.message);
    } catch (e) {
      showProvisionSnack(context, 'Setup failed: $e');
    } finally {
      if (mounted) {
        setState(() => _exiting = false);
      }
    }
  }

  Future<void> _waitForNetworkingNotify() async {
    final config = deviceMqttConfig;
    if (config == null) {
      return;
    }
    final targetMac = (config.staMac ?? widget.session.deviceInfo.mac)
        .toLowerCase();
    final completer = Completer<void>();
    late final StreamSubscription sub;
    sub = AppController.instance.mqttService.messageArrived.listen((event) {
      final parsed = MqttMessage.parse(event.payload);
      if (parsed == null) {
        return;
      }
      if (parsed.msgId != MqttMsgId.NOTIFY_MSG_ID_NETWORKING_STATUS) {
        return;
      }
      if (parsed.mac.toLowerCase() != targetMac) {
        return;
      }
      if (!completer.isCompleted) {
        completer.complete();
      }
    });

    try {
      await completer.future.timeout(const Duration(seconds: 90));
    } on TimeoutException {
      final proceed = await showCommonConfirmDialog(
        context: context,
        message:
            'The APP is unable to subscribe messages from the gateway. Continue anyway?',
        confirmText: 'OK',
        showCancel: false,
        actionColor: AppTheme.titleBarColor,
      );
      if (!proceed && mounted) {
        throw Exception('MQTT networking notify timeout');
      }
    } finally {
      await sub.cancel();
    }
  }

  Future<void> _saveDeviceAndGoHome() async {
    final config = deviceMqttConfig;
    if (config == null) {
      return;
    }

    final mac = (config.staMac ?? widget.session.deviceInfo.mac).toUpperCase();
    final device = GatewayDevice(
      name: config.deviceName ?? widget.session.deviceInfo.name,
      mac: mac,
      mqttInfo: jsonEncode(config.toJson()),
      lwtEnable: config.lwtEnable ? 1 : 0,
      lwtTopic: config.lwtTopic,
      topicPublish: config.topicPublish.isNotEmpty
          ? config.topicPublish
          : MqttMessage.defaultReceiveTopic(mac),
      topicSubscribe: config.topicSubscribe.isNotEmpty
          ? config.topicSubscribe
          : MqttMessage.defaultSendTopic(mac),
      deviceType: widget.deviceType,
      networkType: networkType,
    );

    await AppController.instance.addDevice(device);
    await widget.session.disconnect();

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      AppTheme.slidePageRoute(const HomePage()),
      (route) => false,
    );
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
