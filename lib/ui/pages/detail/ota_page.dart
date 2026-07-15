import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_message.dart';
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

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _startOta() async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) {
      showDetailSnack(context, 'Enter firmware URL');
      return;
    }

    final configId = _otaType == 0
        ? MqttMsgId.CONFIG_MSG_ID_OTA
        : MqttMsgId.CONFIG_MSG_ID_OTA_BLE;

    setState(() => _status = 'Starting OTA...');

    // Keep loading until 3007/3016 or 100s timeout (do not end on 1006/1015 echo).
    var deviceBusy = false;
    MqttIncomingMessage? result;
    try {
      await runMqttTask(context, () async {
        final status = await api.read(
          device,
          MqttMsgId.READ_MSG_ID_DEVICE_STATUS,
        );
        if (status == null) {
          throw StateError('Set up failed');
        }
        if (readInt(status['status']) == 1) {
          deviceBusy = true;
          return;
        }

        final wait = api.waitForAny(
          device,
          {
            MqttMsgId.NOTIFY_MSG_ID_OTA_RESULT,
            MqttMsgId.NOTIFY_MSG_ID_OTA_BLE_RESULT,
          },
          timeout: const Duration(seconds: 100),
        );
        await controller.publishToDevice(
          device,
          configId,
          {'firmware_url': url},
        );
        result = await wait;
      });
    } on StateError catch (error) {
      if (!mounted) return;
      final detail = error.message.trim();
      showDetailSnack(
        context,
        detail.isNotEmpty ? detail : 'Set up failed',
      );
      setState(() => _status = detail.isNotEmpty ? detail : 'Set up failed');
      return;
    } catch (_) {
      if (!mounted) return;
      showDetailSnack(context, 'Set up failed');
      setState(() => _status = 'Set up failed');
      return;
    }

    if (!mounted) return;
    if (deviceBusy) {
      showDetailSnack(context, 'Device is OTA, please wait');
      setState(() => _status = 'Device is OTA, please wait');
      return;
    }
    if (result == null) {
      showDetailSnack(context, 'Update timeout');
      setState(() => _status = 'Update timeout');
      return;
    }

    final code = readInt(result!.data['result_code']);
    final message = code == 1 ? 'Update success!' : 'Update failed!';
    showDetailSnack(context, message);
    setState(() => _status = message);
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
          if (_status.isNotEmpty) SettingsCard(child: Text(_status)),
        ],
      ),
    );
  }
}
