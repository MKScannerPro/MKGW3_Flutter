import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../models/beacon_scan_item.dart';
import '../../../models/gateway_device.dart';
import '../../../services/app_controller.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/provision_common.dart';
import 'beacon/beacon_connect.dart';
import 'beacon/beacon_types.dart';
import 'detail_mqtt_common.dart';

const _spBeaconTypeKey = 'sp_beacon_type';

/// Android [BeaconTypeDialogKgw3] values: 1..=8 + 0=Other.
const _v2PickerEntries = <({int androidType, BeaconProductType type})>[
  (androidType: 1, type: BeaconProductType.bxpBD),
  (androidType: 2, type: BeaconProductType.bxpBCR),
  (androidType: 3, type: BeaconProductType.bxpC),
  (androidType: 4, type: BeaconProductType.bxpD),
  (androidType: 5, type: BeaconProductType.bxpT),
  (androidType: 6, type: BeaconProductType.bxpS),
  (androidType: 7, type: BeaconProductType.pir),
  (androidType: 8, type: BeaconProductType.tof),
  (androidType: 0, type: BeaconProductType.other),
];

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
  bool _connecting = false;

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

  String _macKey(String mac) => normalizeMac(mac);

  void _onScan(BeaconScanEvent event) {
    if (_macKey(event.mac) != _macKey(device.mac)) return;
    setState(() {
      for (final item in event.items) {
        _devices[_macKey(item.mac)] = item;
      }
    });
  }

  Future<void> _connectManual() async {
    final mac = _manualMacCtrl.text.trim();
    if (mac.isEmpty) return;
    await _connectBeacon(mac);
  }

  /// Mirrors Android [BleManagerKgw3V2Activity.onItemChildClick]:
  /// type picker → password (except Other) → MQTT connect with type msg_id.
  Future<void> _connectBeacon(String mac) async {
    if (_connecting) return;

    // Keep scan MAC as reported (Android uses bleDevice.mac as-is).
    final beaconMac = mac.trim();
    if (beaconMac.isEmpty) return;

    final type = device.isV2
        ? await _pickBeaconTypeV2()
        : await _resolveTypeV1(mac);
    if (type == null || !mounted) return;

    String? password;
    if (type != BeaconProductType.other) {
      password = await _promptPassword();
      if (password == null || !mounted) return;
    }

    setState(() => _connecting = true);
    try {
      await runMqttTask(context, () async {
        await connectBeacon(
          context: context,
          device: device,
          api: api,
          type: type,
          beaconMac: beaconMac,
          password: password,
          replaceCurrentRoute: true,
        );
      });
    } catch (error) {
      if (!mounted) return;
      showDetailSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  /// V1: type_code 7 → BXP-B-D + password; otherwise Other (1300).
  Future<BeaconProductType?> _resolveTypeV1(String mac) async {
    final item = _devices[_macKey(mac)];
    if (item != null && item.typeCode == 7) {
      return BeaconProductType.bxpBD;
    }
    return BeaconProductType.other;
  }

  Future<BeaconProductType?> _pickBeaconTypeV2() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_spBeaconTypeKey) ?? 1;
    final initialType = _v2PickerEntries.any((e) => e.androidType == saved)
        ? saved
        : 1;

    if (!mounted) return null;
    final picked = await showDialog<int>(
      context: context,
      builder: (context) => _BeaconTypeDialog(initialAndroidType: initialType),
    );
    if (picked == null) return null;

    await prefs.setInt(_spBeaconTypeKey, picked);
    return _v2PickerEntries.firstWhere((e) => e.androidType == picked).type;
  }

  Future<String?> _promptPassword() {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _PasswordDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _devices.values.toList()
      ..sort((a, b) => b.rssi.compareTo(a.rssi));

    return DetailScaffold(
      title: 'BLE Manager',
      body: Stack(
        children: [
          ListView(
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
                    BlueValueButton(
                      text: 'Connect',
                      onTap: _connecting ? null : _connectManual,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Scanned (${list.length})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              ...list.map(
                (item) => SettingsCard(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: InkWell(
                    onTap: _connecting
                        ? null
                        : () => _connectBeacon(item.mac),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.advName.isNotEmpty ? item.advName : item.mac,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text('${item.typeName} · ${item.rssi} dBm'),
                        Text(
                          item.mac,
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_connecting)
            const ColoredBox(
              color: Color(0x33000000),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog();

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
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
      title: const Text('Please enter password'),
      content: TextField(
        controller: _controller,
        obscureText: true,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: 'Password',
          border: UnderlineInputBorder(),
        ),
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Confirm'),
        ),
      ],
    );
  }
}

class _BeaconTypeDialog extends StatefulWidget {
  const _BeaconTypeDialog({required this.initialAndroidType});

  final int initialAndroidType;

  @override
  State<_BeaconTypeDialog> createState() => _BeaconTypeDialogState();
}

class _BeaconTypeDialogState extends State<_BeaconTypeDialog> {
  late int _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialAndroidType;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Beacon Type', textAlign: TextAlign.center),
      contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      content: SizedBox(
        width: 260,
        child: RadioGroup<int>(
          groupValue: _selected,
          onChanged: (value) {
            if (value != null) setState(() => _selected = value);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in _v2PickerEntries)
                RadioListTile<int>(
                  dense: true,
                  title: Text(entry.type.label),
                  value: entry.androidType,
                ),
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.spaceEvenly,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _selected),
          child: const Text('Confirm'),
        ),
      ],
    );
  }
}
