import 'package:flutter/material.dart';

import '../../../../models/gateway_device.dart';
import '../../../../mqtt/mqtt_msg_id.dart';
import '../../../widgets/device_detail/settings_widgets.dart';
import '../../add/provision_common.dart';
import 'beacon_connect.dart';
import 'beacon_types.dart';
import 'beacon_dfu_page.dart';
import '../detail_mqtt_common.dart';

class BxpBdPage extends StatefulWidget {
  const BxpBdPage({
    super.key,
    required this.device,
    required this.beaconInfo,
  });

  final GatewayDevice device;
  final BeaconInfo beaconInfo;

  @override
  State<BxpBdPage> createState() => _BxpBdPageState();
}

class _BxpBdPageState extends State<BxpBdPage> with MqttDetailPageMixin<BxpBdPage> {
  @override
  GatewayDevice get device => widget.device;

  final _flashTimeCtrl = TextEditingController(text: '3');
  final _flashIntervalCtrl = TextEditingController(text: '1');

  @override
  void dispose() {
    _flashTimeCtrl.dispose();
    _flashIntervalCtrl.dispose();
    super.dispose();
  }

  Future<void> _disconnect() async {
    final ok = await saveWithFeedback(
      () => disconnectBeacon(
        device: device,
        api: api,
        beaconMac: widget.beaconInfo.mac,
      ),
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  Future<void> _powerOff() async {
    await saveWithFeedback(
      () => api.config(
        device,
        MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_D_POWER_OFF,
        {'mac': widget.beaconInfo.mac},
      ),
      successMessage: 'Power off sent',
    );
  }

  Future<void> _ledControl() async {
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_BLE_BXP_BUTTON_LED, {
        'mac': widget.beaconInfo.mac,
        'flash_time': int.tryParse(_flashTimeCtrl.text.trim()) ?? 3,
        'flash_interval': int.tryParse(_flashIntervalCtrl.text.trim()) ?? 1,
      }),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
          Text(value),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.beaconInfo;
    return DetailScaffold(
      title: 'BXP-B-D',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: Column(
              children: [
                _infoRow('MAC', info.mac),
                _infoRow('Model', info.productModel),
                _infoRow('Manufacturer', info.companyName),
                _infoRow('Firmware', info.firmwareVersion),
                _infoRow('Hardware', info.hardwareVersion),
                _infoRow('Software', info.softwareVersion),
                _infoRow('Battery', '${info.batteryMv} mV'),
              ],
            ),
          ),
          SettingsCard(
            child: Column(
              children: [
                SettingsWideTextField(
                  controller: _flashTimeCtrl,
                  label: 'LED Flash Time (s)',
                  keyboardType: TextInputType.number,
                ),
                const SettingsDivider(),
                SettingsWideTextField(
                  controller: _flashIntervalCtrl,
                  label: 'LED Flash Interval (s)',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 8),
                BlueValueButton(text: 'LED Control', onTap: _ledControl),
              ],
            ),
          ),
          SettingsCard(
            child: Column(
              children: [
                BlueValueButton(text: 'Disconnect', onTap: _disconnect),
                const SizedBox(height: 8),
                BlueValueButton(text: 'Power Off', onTap: _powerOff),
                const SizedBox(height: 8),
                BlueValueButton(
                  text: 'DFU',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => BeaconDfuPage(
                        device: device,
                        beaconMac: info.mac,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BeaconPlaceholderPage extends StatefulWidget {
  const BeaconPlaceholderPage({
    super.key,
    required this.device,
    required this.beaconInfo,
    required this.productType,
  });

  final GatewayDevice device;
  final BeaconInfo beaconInfo;
  final BeaconProductType productType;

  @override
  State<BeaconPlaceholderPage> createState() => _BeaconPlaceholderPageState();
}

class _BeaconPlaceholderPageState extends State<BeaconPlaceholderPage>
    with MqttDetailPageMixin<BeaconPlaceholderPage> {
  @override
  GatewayDevice get device => widget.device;

  Future<void> _disconnect() async {
    final ok = await saveWithFeedback(
      () => disconnectBeacon(
        device: device,
        api: api,
        beaconMac: widget.beaconInfo.mac,
      ),
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  Future<void> _powerOff() async {
    final msgId = widget.productType.powerOffMsgId;
    if (msgId == 0) return;
    await saveWithFeedback(
      () => api.config(device, msgId, {'mac': widget.beaconInfo.mac}),
      successMessage: 'Power off sent',
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: widget.productType.label,
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Connected: ${widget.beaconInfo.mac}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                if (widget.beaconInfo.productModel.isNotEmpty)
                  Text('Model: ${widget.beaconInfo.productModel}'),
                const SizedBox(height: 8),
                const Text(
                  'Full configuration UI for this beacon type is not yet implemented.',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
          SettingsCard(
            child: Column(
              children: [
                BlueValueButton(text: 'Disconnect', onTap: _disconnect),
                if (widget.productType.powerOffMsgId != 0) ...[
                  const SizedBox(height: 8),
                  BlueValueButton(text: 'Power Off', onTap: _powerOff),
                ],
                const SizedBox(height: 8),
                BlueValueButton(
                  text: 'DFU',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => BeaconDfuPage(
                        device: device,
                        beaconMac: widget.beaconInfo.mac,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
