import 'dart:async';

import 'package:flutter/material.dart';

import '../../../models/beacon_scan_item.dart';
import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_device_api.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../../services/app_controller.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import 'beacon/beacon_connect.dart';
import 'beacon/beacon_types.dart';
import 'ble_manager_page.dart';
import 'detail_mqtt_common.dart';
import 'device_setting_page.dart';
import 'scanner_upload_option_page.dart';

class DeviceDetailPage extends StatefulWidget {
  const DeviceDetailPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<DeviceDetailPage> createState() => _DeviceDetailPageState();
}

class _DeviceDetailPageState extends State<DeviceDetailPage>
    with MqttDetailPageMixin<DeviceDetailPage> {
  @override
  GatewayDevice get device => widget.device;

  bool _scanEnabled = false;
  int _scanInterval = 0;
  bool _loading = true;
  final List<BeaconScanItem> _beacons = [];
  StreamSubscription<BeaconScanEvent>? _scanSub;
  final _intervalCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scanSub = controller.beaconScanResults.listen(_onScanEvent);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadScanConfig());
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    _intervalCtrl.dispose();
    super.dispose();
  }

  void _onScanEvent(BeaconScanEvent event) {
    if (event.mac.toLowerCase() != device.mac.toLowerCase()) {
      return;
    }
    setState(() {
      for (final item in event.items) {
        final index = _beacons.indexWhere(
          (existing) => existing.mac.toLowerCase() == item.mac.toLowerCase(),
        );
        if (index >= 0) {
          _beacons[index] = item;
        } else {
          _beacons.insert(0, item);
        }
      }
    });
  }

  Future<void> _loadScanConfig() async {
    await loadWithFeedback(() async {
      final data = await api.read(
        device,
        MqttMsgId.READ_MSG_ID_SCAN_CONFIG,
      );
      if (!mounted || data == null) {
        setState(() => _loading = false);
        return;
      }
      setState(() {
        _scanEnabled = readInt(data['scan_switch']) == 1;
        _scanInterval = readInt(data['interval']);
        _intervalCtrl.text = _scanInterval > 0 ? '$_scanInterval' : '';
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _setScanConfig() async {
    _scanInterval = int.tryParse(_intervalCtrl.text.trim()) ?? 0;
    await saveWithFeedback(() async {
      return api.config(device, MqttMsgId.CONFIG_MSG_ID_SCAN_CONFIG, {
        'scan_switch': _scanEnabled ? 1 : 0,
        if (_scanInterval > 0) 'interval': _scanInterval,
      });
    });
  }

  Future<void> _onBeaconTap(BeaconScanItem beacon) async {
    var type = BeaconProductType.fromTypeCode(beacon.typeCode);
    if (type == null) {
      final selected = await showBottomPicker(
        context: context,
        options: BeaconProductType.selectableTypes.map((t) => t.label).toList(),
        selectedIndex: 0,
      );
      if (selected == null || !mounted) return;
      type = BeaconProductType.selectableTypes[selected];
    }

    String? password;
    if (type == BeaconProductType.bxpBD) {
      password = await _promptPassword();
      if (!mounted) return;
    }

    try {
      await runMqttTask(context, () async {
        await connectBeacon(
          context: context,
          device: device,
          api: api,
          type: type!,
          beaconMac: beacon.mac,
          password: password,
        );
      });
    } catch (error) {
      if (!mounted) return;
      showDetailSnack(context, error.toString());
    }
  }

  Future<String?> _promptPassword() async {
    final ctrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('BLE Password'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          decoration: const InputDecoration(hintText: 'Password'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ctrl.text),
            child: const Text('Connect'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final title = device.name.isNotEmpty ? device.name : device.mac;
    return DetailScaffold(
      title: title,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SettingsSwitchRow(
                        label: 'Scan Enable',
                        value: _scanEnabled,
                        onChanged: (value) {
                          setState(() => _scanEnabled = value);
                          _setScanConfig();
                        },
                      ),
                      const SettingsDivider(),
                      SettingsLabelRow(
                        label: 'Scan Interval (s)',
                        child: SettingsTextField(
                          controller: _intervalCtrl,
                          width: 80,
                          hint: '0',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: BlueValueButton(
                          text: 'Save',
                          onTap: _setScanConfig,
                        ),
                      ),
                    ],
                  ),
                ),
                SettingsCard(
                  child: Column(
                    children: [
                      SettingsNavRow(
                        title: 'Scanner & Upload Option',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ScannerUploadOptionPage(device: device),
                          ),
                        ),
                      ),
                      const SettingsDivider(),
                      SettingsNavRow(
                        title: 'Device Setting',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => DeviceSettingPage(device: device),
                          ),
                        ),
                      ),
                      const SettingsDivider(),
                      SettingsNavRow(
                        title: 'Manage BLE devices',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => BleManagerPage(device: device),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_scanEnabled) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Scanned Beacons (${_beacons.length})',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  if (_beacons.isEmpty)
                    const SettingsCard(
                      child: Text('Waiting for scan results...'),
                    )
                  else
                    ..._beacons.map(
                      (beacon) => SettingsCard(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: InkWell(
                          onTap: () => _onBeaconTap(beacon),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                beacon.advName.isNotEmpty
                                    ? beacon.advName
                                    : beacon.mac,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${beacon.typeName} · ${beacon.rssi} dBm',
                                style: const TextStyle(fontSize: 13),
                              ),
                              Text(
                                beacon.mac,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}
