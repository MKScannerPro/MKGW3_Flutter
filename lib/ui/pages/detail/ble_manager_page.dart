import 'dart:async';

import 'package:flutter/material.dart';

import '../../../models/beacon_scan_item.dart';
import '../../../models/gateway_device.dart';
import '../../../services/app_controller.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/provision_common.dart';
import 'beacon/beacon_connect.dart';
import 'beacon/beacon_types.dart';
import 'detail_mqtt_common.dart';

class BleManagerPage extends StatefulWidget {
  const BleManagerPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<BleManagerPage> createState() => _BleManagerPageState();
}

class _BleManagerPageState extends State<BleManagerPage>
    with MqttDetailPageMixin<BleManagerPage> {
  @override
  GatewayDevice get device => widget.device;

  final Map<String, BeaconScanItem> _devices = {};
  final _manualMacCtrl = TextEditingController();
  StreamSubscription<BeaconScanEvent>? _scanSub;

  @override
  void initState() {
    super.initState();
    _scanSub = controller.beaconScanResults.listen(_onScan);
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    _manualMacCtrl.dispose();
    super.dispose();
  }

  void _onScan(BeaconScanEvent event) {
    if (event.mac.toLowerCase() != device.mac.toLowerCase()) return;
    setState(() {
      for (final item in event.items) {
        _devices[item.mac.toLowerCase()] = item;
      }
    });
  }

  Future<void> _connectManual() async {
    final mac = formatMac(_manualMacCtrl.text.trim());
    if (mac.isEmpty) return;
    await _connect(mac, null);
  }

  Future<void> _connect(String mac, BeaconProductType? autoType) async {
    BeaconProductType? type = autoType ?? BeaconProductType.fromTypeCode(
      _devices[mac.toLowerCase()]?.typeCode ?? 10,
    );

    if (type == null) {
      final picked = await showBottomPicker(
        context: context,
        options: BeaconProductType.selectableTypes.map((t) => t.label).toList(),
        selectedIndex: 0,
      );
      if (picked == null || !mounted) return;
      type = BeaconProductType.selectableTypes[picked];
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
          beaconMac: mac,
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
    final list = _devices.values.toList()
      ..sort((a, b) => b.rssi.compareTo(a.rssi));

    return DetailScaffold(
      title: 'BLE Manager',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: Column(
              children: [
                SettingsWideTextField(
                  controller: _manualMacCtrl,
                  label: 'Manual MAC',
                  hint: 'AA:BB:CC:DD:EE:FF',
                ),
                const SizedBox(height: 8),
                BlueValueButton(text: 'Connect', onTap: _connectManual),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('Scanned (${list.length})',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          ...list.map(
            (item) => SettingsCard(
              margin: const EdgeInsets.only(bottom: 6),
              child: InkWell(
                onTap: () => _connect(
                  item.mac,
                  BeaconProductType.fromTypeCode(item.typeCode),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.advName.isNotEmpty ? item.advName : item.mac,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text('${item.typeName} · ${item.rssi} dBm'),
                    Text(item.mac, style: const TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
