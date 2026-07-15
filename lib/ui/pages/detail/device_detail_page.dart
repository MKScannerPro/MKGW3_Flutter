import 'dart:async';

import 'package:flutter/material.dart';

import '../../../models/beacon_scan_item.dart';
import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../../services/app_controller.dart';
import '../../theme/device_detail_theme.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import 'beacon/beacon_connected.dart';
import 'beacon/beacon_connect.dart';
import 'beacon/beacon_types.dart';
import 'ble_manager_page.dart';
import 'detail_mqtt_common.dart';
import 'device_setting_page.dart';
import 'scanner_upload_option_page.dart';

/// Gateway detail — mirrors Android [DeviceDetailKgw3Activity].
/// MQTT 2040/1040 only carry [scan_switch] (no interval).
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
  bool _loading = true;
  final List<BeaconScanItem> _beacons = [];
  StreamSubscription<BeaconScanEvent>? _scanSub;

  @override
  void initState() {
    super.initState();
    _scanSub = controller.beaconScanResults.listen(_onScanEvent);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadScanConfig());
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    super.dispose();
  }

  void _onScanEvent(BeaconScanEvent event) {
    if (normalizeMac(event.mac) != normalizeMac(device.mac)) {
      return;
    }
    setState(() {
      for (final item in event.items) {
        _beacons.insert(0, item);
      }
    });
  }

  Future<void> _loadScanConfig() async {
    await loadWithFeedback(() async {
      final data = await api.read(
        device,
        MqttMsgId.READ_MSG_ID_SCAN_CONFIG,
      );
      if (!mounted) return;
      setState(() {
        _scanEnabled = readInt(data?['scan_switch']) == 1;
        if (!_scanEnabled) {
          _beacons.clear();
        }
        _loading = false;
      });
    }, onTimeout: () {
      if (mounted) setState(() => _loading = false);
    });
  }

  Future<void> _onScanSwitch() async {
    final next = !_scanEnabled;
    setState(() {
      _scanEnabled = next;
      if (!next) {
        _beacons.clear();
      }
    });
    final ok = await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_SCAN_CONFIG, {
        'scan_switch': next ? 1 : 0,
      }),
    );
    if (!ok && mounted) {
      setState(() {
        _scanEnabled = !next;
        if (!_scanEnabled) {
          _beacons.clear();
        }
      });
    }
  }

  Future<void> _onManageBleDevices() async {
    try {
      await runMqttTask(context, () async {
        await navigateManageBleDevices(
          context: context,
          device: device,
          api: api,
          bleManagerBuilder: () => BleManagerPage(device: device),
        );
      });
    } catch (error) {
      if (!mounted) return;
      showDetailSnack(context, error.toString());
    }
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
    if (type != BeaconProductType.other) {
      password = await _promptPassword();
      if (password == null || !mounted) return;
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

  Future<String?> _promptPassword() {
    return showDialog<String>(
      context: context,
      builder: (context) => const _BlePasswordDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = device.name.isNotEmpty ? device.name : device.mac;
    return Scaffold(
      backgroundColor: DeviceDetailTheme.background,
      appBar: AppBar(
        backgroundColor: DeviceDetailTheme.primary,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_horiz, color: Colors.white),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DeviceSettingPage(device: device),
                ),
              );
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DeviceDetailTheme.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ScannerUploadOptionPage(device: device),
                          ),
                        );
                      },
                      child: const Text(
                        'Scanner and Upload option',
                        style: TextStyle(fontSize: 15),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  child: SettingsSwitchRow(
                    label: 'Scanner',
                    value: _scanEnabled,
                    onChanged: (_) => _onScanSwitch(),
                  ),
                ),
                if (_scanEnabled) ...[
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _onManageBleDevices,
                      child: const SizedBox(
                        height: 40,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Manage BLE devices',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: DeviceDetailTheme.textPrimary,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                color: DeviceDetailTheme.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                    child: Text(
                      '${_beacons.length} Devices',
                      style: const TextStyle(
                        fontSize: 15,
                        color: DeviceDetailTheme.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: _beacons.isEmpty
                        ? const Center(
                            child: Text(
                              'Waiting for scan results...',
                              style: TextStyle(
                                color: DeviceDetailTheme.textSecondary,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.only(top: 10),
                            itemCount: _beacons.length,
                            separatorBuilder: (_, _) =>
                                Container(height: 1, color: DeviceDetailTheme.divider),
                            itemBuilder: (context, index) {
                              final beacon = _beacons[index];
                              return Material(
                                color: Colors.white,
                                child: InkWell(
                                  onTap: () => _onBeaconTap(beacon),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          beacon.advName.isNotEmpty
                                              ? beacon.advName
                                              : beacon.mac,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 15,
                                            color: DeviceDetailTheme.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${beacon.typeName}  ${beacon.rssi}dBm',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: DeviceDetailTheme.textSecondary,
                                          ),
                                        ),
                                        Text(
                                          beacon.mac,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: DeviceDetailTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ] else
                  const Expanded(child: SizedBox.shrink()),
              ],
            ),
    );
  }
}

class _BlePasswordDialog extends StatefulWidget {
  const _BlePasswordDialog();

  @override
  State<_BlePasswordDialog> createState() => _BlePasswordDialogState();
}

class _BlePasswordDialogState extends State<_BlePasswordDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('BLE Password'),
      content: TextField(
        controller: _controller,
        obscureText: true,
        decoration: const InputDecoration(hintText: 'Password'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Connect'),
        ),
      ],
    );
  }
}
