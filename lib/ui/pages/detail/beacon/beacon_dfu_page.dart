import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../models/gateway_device.dart';
import '../../../../mqtt/mqtt_message.dart';
import '../../../../mqtt/mqtt_msg_id.dart';
import '../../../widgets/device_detail/settings_widgets.dart';
import '../../add/provision_common.dart';
import '../../../../mqtt/mqtt_device_api.dart';
import '../detail_mqtt_common.dart';

class BeaconDfuPage extends StatefulWidget {
  const BeaconDfuPage({
    super.key,
    required this.device,
    required this.beaconMac,
  });

  final GatewayDevice device;
  final String beaconMac;

  @override
  State<BeaconDfuPage> createState() => _BeaconDfuPageState();
}

class _BeaconDfuPageState extends State<BeaconDfuPage>
    with MqttDetailPageMixin<BeaconDfuPage> {
  @override
  GatewayDevice get device => widget.device;

  final _urlCtrl = TextEditingController();
  int _progress = 0;
  String _status = '';
  StreamSubscription<MqttIncomingMessage>? _sub;

  int get _configMsgId => device.isV2
      ? MqttMsgId.CONFIG_MSG_ID_BLE_DFU_BATCH
      : MqttMsgId.CONFIG_MSG_ID_BLE_DFU;

  int get _progressNotifyId => device.isV2
      ? MqttMsgId.NOTIFY_MSG_ID_BLE_DFU_PERCENT_BATCH
      : MqttMsgId.NOTIFY_MSG_ID_BLE_DFU_PERCENT;

  int get _resultNotifyId => device.isV2
      ? MqttMsgId.NOTIFY_MSG_ID_BLE_DFU_RESULT_BATCH
      : MqttMsgId.NOTIFY_MSG_ID_BLE_DFU_RESULT;

  @override
  void dispose() {
    _sub?.cancel();
    _urlCtrl.dispose();
    super.dispose();
  }

  void _listenProgress() {
    _sub?.cancel();
    _sub = controller.mqttMessages.listen((message) {
      if (message.mac.toLowerCase() != device.mac.toLowerCase()) return;
      if (message.msgId == _progressNotifyId) {
        setState(() {
          _progress = readInt(message.data['percent']);
          _status = 'Progress: $_progress%';
        });
      }
      if (message.msgId == _resultNotifyId) {
        final code = readInt(message.data['result_code']);
        setState(() {
          _status = code == 0
              ? 'DFU succeed'
              : 'DFU failed: ${message.data['result_msg'] ?? code}';
        });
      }
    });
  }

  Future<void> _startDfu() async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) {
      showDetailSnack(context, 'Enter DFU URL');
      return;
    }

    _listenProgress();
    setState(() {
      _progress = 0;
      _status = 'Starting DFU...';
    });

    final payload = device.isV2
        ? {'url': url, 'mac_list': [widget.beaconMac]}
        : {'mac': widget.beaconMac, 'url': url};

    await saveWithFeedback(
      () => api.config(device, _configMsgId, payload),
      successMessage: 'DFU command sent',
      failureMessage: 'DFU command failed',
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Beacon DFU',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: Text('Beacon MAC: ${widget.beaconMac}'),
          ),
          SettingsCard(
            child: SettingsWideTextField(
              controller: _urlCtrl,
              label: 'Firmware URL',
            ),
          ),
          SettingsCard(
            child: BlueValueButton(text: 'Start DFU', onTap: _startDfu),
          ),
          if (_progress > 0)
            SettingsCard(
              child: LinearProgressIndicator(
                value: _progress / 100,
                color: const Color(0xFF0188CC),
              ),
            ),
          if (_status.isNotEmpty)
            SettingsCard(child: Text(_status)),
        ],
      ),
    );
  }
}
