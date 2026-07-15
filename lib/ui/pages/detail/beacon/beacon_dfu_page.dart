import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../models/gateway_device.dart';
import '../../../../mqtt/mqtt_message.dart';
import '../../../../mqtt/mqtt_msg_id.dart';
import '../../../widgets/device_detail/settings_widgets.dart';
import '../../add/provision_common.dart';
import '../detail_mqtt_common.dart';

class BeaconDfuPage extends StatefulWidget {
  const BeaconDfuPage({
    super.key,
    required this.device,
    required this.beaconMac,
    required this.beaconType,
  });

  final GatewayDevice device;
  final String beaconMac;
  /// Protocol / dialog beacon type for batch DFU (e.g. BXP-S = 6).
  final int beaconType;

  @override
  State<BeaconDfuPage> createState() => _BeaconDfuPageState();
}

class _BeaconDfuPageState extends State<BeaconDfuPage>
    with MqttDetailPageMixin<BeaconDfuPage> {
  @override
  GatewayDevice get device => widget.device;

  final _firmwareUrlCtrl = TextEditingController();
  final _initDataUrlCtrl = TextEditingController();
  int _progress = 0;
  String _status = '';
  StreamSubscription<MqttIncomingMessage>? _sub;

  bool get _isBatch => device.isV2;

  /// BXP-T / BXP-S do not need init data URL (Android hides the field).
  bool get _requiresInitData =>
      widget.beaconType != 5 && widget.beaconType != 6;

  int get _configMsgId => _isBatch
      ? MqttMsgId.CONFIG_MSG_ID_BLE_DFU_BATCH
      : MqttMsgId.CONFIG_MSG_ID_BLE_DFU;

  int get _progressNotifyId => _isBatch
      ? MqttMsgId.NOTIFY_MSG_ID_BLE_DFU_PERCENT_BATCH
      : MqttMsgId.NOTIFY_MSG_ID_BLE_DFU_PERCENT;

  int get _resultNotifyId => _isBatch
      ? MqttMsgId.NOTIFY_MSG_ID_BLE_DFU_RESULT_BATCH
      : MqttMsgId.NOTIFY_MSG_ID_BLE_DFU_RESULT;

  /// PIR / TOF use fixed password in batch DFU.
  String get _blePassword =>
      (widget.beaconType == 7 || widget.beaconType == 8) ? 'MOKOMOKO' : '';

  @override
  void dispose() {
    _sub?.cancel();
    _firmwareUrlCtrl.dispose();
    _initDataUrlCtrl.dispose();
    super.dispose();
  }

  void _listenProgress() {
    _sub?.cancel();
    _sub = controller.mqttMessages.listen((message) {
      if (message.mac.toLowerCase() != device.mac.toLowerCase()) return;
      if (message.msgId == _progressNotifyId) {
        setState(() {
          _progress = readInt(message.data['percent']);
          _status = 'Beacon DFU process: $_progress%';
        });
      } else if (message.msgId == _resultNotifyId) {
        if (_isBatch) {
          final status = readInt(message.data['status']);
          if (status <= 0) return;
          setState(() {
            _status = status == 1
                ? 'Beacon DFU successfully!'
                : 'Beacon DFU failed!';
          });
          if (status == 1 && mounted) {
            showDetailSnack(context, 'Beacon DFU successfully!');
            Navigator.of(context).pop(true);
          } else if (mounted) {
            showDetailSnack(context, 'Beacon DFU failed!');
          }
        } else {
          final code = readInt(message.data['result_code']);
          setState(() {
            _status = code == 0
                ? 'Beacon DFU successfully!'
                : 'Beacon DFU failed!';
          });
          if (mounted) {
            showDetailSnack(context, _status);
            if (code == 0) Navigator.of(context).pop(true);
          }
        }
      } else if (_isBatch &&
          message.msgId == MqttMsgId.NOTIFY_MSG_ID_BLE_DFU_FAILED_BATCH) {
        final code = readInt(message.data['multi_dfu_result_code']);
        if (code == 0) {
          setState(() => _status = 'Beacon DFU failed!');
          if (mounted) showDetailSnack(context, 'Beacon DFU failed!');
        }
      }
    });
  }

  Map<String, dynamic> _buildPayload({
    required String firmwareUrl,
    required String initDataUrl,
  }) {
    if (_isBatch) {
      return {
        'beacon_type': widget.beaconType,
        'firmware_url': firmwareUrl,
        'init_data_url': initDataUrl,
        'ble_dev': [
          {
            'mac': widget.beaconMac,
            'passwd': _blePassword,
          },
        ],
      };
    }
    return {
      'mac': widget.beaconMac,
      'firmware_url': firmwareUrl,
      'init_data_url': initDataUrl,
    };
  }

  Future<void> _startDfu() async {
    final firmwareUrl = _firmwareUrlCtrl.text.trim();
    final initDataUrl = _initDataUrlCtrl.text.trim();
    if (firmwareUrl.isEmpty || (_requiresInitData && initDataUrl.isEmpty)) {
      showDetailSnack(context, 'File URL error');
      return;
    }

    _listenProgress();
    setState(() {
      _progress = 0;
      _status = 'Starting DFU...';
    });

    await saveWithFeedback(
      () => api.config(
        device,
        _configMsgId,
        _buildPayload(
          firmwareUrl: firmwareUrl,
          initDataUrl: _requiresInitData ? initDataUrl : '',
        ),
      ),
      successMessage: 'Set up succeed',
      failureMessage: 'Set up failed',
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
              controller: _firmwareUrlCtrl,
              label: 'Firmware file URL',
            ),
          ),
          if (_requiresInitData)
            SettingsCard(
              child: SettingsWideTextField(
                controller: _initDataUrlCtrl,
                label: 'Init data file URL',
              ),
            ),
          SettingsCard(
            child: BlueValueButton(text: 'Start update', onTap: _startDfu),
          ),
          if (_progress > 0)
            SettingsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LinearProgressIndicator(
                    value: _progress / 100,
                    color: const Color(0xFF0188CC),
                  ),
                  const SizedBox(height: 8),
                  Text('$_progress%'),
                ],
              ),
            ),
          if (_status.isNotEmpty) SettingsCard(child: Text(_status)),
        ],
      ),
    );
  }
}
