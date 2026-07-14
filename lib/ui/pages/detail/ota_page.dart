import 'dart:async';

import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/provision_common.dart';
import 'detail_mqtt_common.dart';

class OtaPage extends StatefulWidget {
  const OtaPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<OtaPage> createState() => _OtaPageState();
}

class _OtaPageState extends State<OtaPage> with MqttDetailPageMixin<OtaPage> {
  @override
  GatewayDevice get device => widget.device;

  final _urlCtrl = TextEditingController();
  int _otaType = 0;
  String _status = '';
  StreamSubscription<dynamic>? _notifySub;

  @override
  void dispose() {
    _notifySub?.cancel();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _startOta() async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) {
      showDetailSnack(context, 'Enter firmware URL');
      return;
    }

    final status = await api.read(device, MqttMsgId.READ_MSG_ID_DEVICE_STATUS);
    if (readInt(status?['status']) == 1) {
      showDetailSnack(context, 'Device is OTA, please wait');
      return;
    }

    final configId = _otaType == 0
        ? MqttMsgId.CONFIG_MSG_ID_OTA
        : MqttMsgId.CONFIG_MSG_ID_OTA_BLE;
    final notifyId = _otaType == 0
        ? MqttMsgId.NOTIFY_MSG_ID_OTA_RESULT
        : MqttMsgId.NOTIFY_MSG_ID_OTA_BLE_RESULT;

    setState(() => _status = 'Starting OTA...');

    _notifySub?.cancel();
    final waitFuture = api.waitFor(
      device,
      notifyId,
      timeout: const Duration(seconds: 100),
    );

    final ok = await saveWithFeedback(
      () => api.config(device, configId, {'url': url}),
      successMessage: 'OTA command sent',
      failureMessage: 'OTA command failed',
    );
    if (!ok) return;

    final result = await waitFuture;
    if (!mounted) return;
    if (result == null) {
      setState(() => _status = 'OTA timed out');
      return;
    }
    final code = readInt(result.data['result_code']);
    setState(
      () => _status = code == 0
          ? 'OTA succeed'
          : 'OTA failed: ${result.data['result_msg'] ?? code}',
    );
  }

  Future<void> _pickType() async {
    final picked = await showBottomPicker(
      context: context,
      options: otaTypeOptions,
      selectedIndex: _otaType,
    );
    if (picked != null) {
      setState(() => _otaType = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'OTA',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: SettingsNavRow(
              title: 'OTA Type',
              trailing: otaTypeOptions[_otaType],
              onTap: _pickType,
            ),
          ),
          SettingsCard(
            child: SettingsWideTextField(
              controller: _urlCtrl,
              label: 'Firmware URL',
            ),
          ),
          SettingsCard(
            child: BlueValueButton(text: 'Start OTA', onTap: _startOta),
          ),
          if (_status.isNotEmpty)
            SettingsCard(child: Text(_status)),
        ],
      ),
    );
  }
}
