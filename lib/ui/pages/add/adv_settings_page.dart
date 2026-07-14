import 'package:flutter/material.dart';
import 'package:mkgw3_flutter/ble/mkgw3.dart';
import 'package:mkgw3_flutter/ble/mkgw3_params_key.dart';

import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import 'ble_param_utils.dart';
import 'provision_common.dart';

class AdvSettingsPage extends StatefulWidget {
  const AdvSettingsPage({super.key, required this.session});

  final Mkgw3DeviceSession session;

  @override
  State<AdvSettingsPage> createState() => _AdvSettingsPageState();
}

class _AdvSettingsPageState extends State<AdvSettingsPage>
    with ProvisionDisconnectMixin<AdvSettingsPage> {
  bool _enabled = false;
  bool _connectable = false;
  int _txPowerIndex = 8;
  int _rssi1m = 0;
  final _majorCtrl = TextEditingController();
  final _minorCtrl = TextEditingController();
  final _uuidCtrl = TextEditingController();
  final _intervalCtrl = TextEditingController(text: '100');
  bool _loading = true;

  @override
  Mkgw3DeviceSession get provisionSession => widget.session;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _majorCtrl.dispose();
    _minorCtrl.dispose();
    _uuidCtrl.dispose();
    _intervalCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      await runProvisionTask(context, () async {
        _enabled = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.iBeaconSwitch),
        ) == 1;
        _majorCtrl.text = '${readU16(await readParam(widget.session, Mkgw3ParamsKey.iBeaconMajor))}';
        _minorCtrl.text = '${readU16(await readParam(widget.session, Mkgw3ParamsKey.iBeaconMinor))}';
        _uuidCtrl.text = readString(
          await readParam(widget.session, Mkgw3ParamsKey.iBeaconUuid),
        );
        _intervalCtrl.text = '${readU16(await readParam(widget.session, Mkgw3ParamsKey.iBeaconAdInterval))}';
        _txPowerIndex = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.iBeaconTxPower),
        ).clamp(0, kMkgw3TxPowerLabels.length - 1);
        _rssi1m = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.iBeaconRssi1M),
        );
        _connectable = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.iBeaconConnectable),
        ) == 1;
        if (mounted) setState(() => _loading = false);
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<int> _uuidBytes(String uuid) {
    final normalized = uuid.replaceAll('-', '').replaceAll(':', '');
    final bytes = <int>[];
    for (var i = 0; i < normalized.length; i += 2) {
      if (i + 2 > normalized.length) break;
      bytes.add(int.parse(normalized.substring(i, i + 2), radix: 16));
    }
    while (bytes.length < 16) {
      bytes.add(0);
    }
    return bytes.take(16).toList();
  }

  Future<void> _save() async {
    final major = int.tryParse(_majorCtrl.text.trim()) ?? 0;
    final minor = int.tryParse(_minorCtrl.text.trim()) ?? 0;
    final interval = int.tryParse(_intervalCtrl.text.trim()) ?? 100;

    try {
      await runProvisionTask(context, () async {
        final results = await Future.wait([
          writeParam(
            widget.session,
            Mkgw3ParamsKey.iBeaconSwitch,
            [_enabled ? 1 : 0],
          ),
          writeParam(
            widget.session,
            Mkgw3ParamsKey.iBeaconMajor,
            [(major >> 8) & 0xFF, major & 0xFF],
          ),
          writeParam(
            widget.session,
            Mkgw3ParamsKey.iBeaconMinor,
            [(minor >> 8) & 0xFF, minor & 0xFF],
          ),
          writeParam(
            widget.session,
            Mkgw3ParamsKey.iBeaconUuid,
            _uuidBytes(_uuidCtrl.text.trim()),
          ),
          writeParam(
            widget.session,
            Mkgw3ParamsKey.iBeaconAdInterval,
            [(interval >> 8) & 0xFF, interval & 0xFF],
          ),
          writeParam(
            widget.session,
            Mkgw3ParamsKey.iBeaconTxPower,
            [_txPowerIndex],
          ),
          writeParam(
            widget.session,
            Mkgw3ParamsKey.iBeaconRssi1M,
            [_rssi1m & 0xFF],
          ),
          writeParam(
            widget.session,
            Mkgw3ParamsKey.iBeaconConnectable,
            [_connectable ? 1 : 0],
          ),
        ]);
        if (results.any((ok) => !ok)) {
          throw Mkgw3BleException('Adv settings failed');
        }
        if (!mounted) return;
        showProvisionSnack(context, 'Setup succeed!');
        Navigator.of(context).pop(true);
      });
    } on Mkgw3BleException catch (e) {
      showProvisionSnack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Adv Settings',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsSwitchRow(
                    label: 'iBeacon Enable',
                    value: _enabled,
                    onChanged: (v) => setState(() => _enabled = v),
                  ),
                ),
                if (_enabled) ...[
                  SettingsCard(
                    child: Column(
                      children: [
                        SettingsWideTextField(
                          controller: _majorCtrl,
                          label: 'Major',
                          keyboardType: TextInputType.number,
                        ),
                        const SettingsDivider(),
                        SettingsWideTextField(
                          controller: _minorCtrl,
                          label: 'Minor',
                          keyboardType: TextInputType.number,
                        ),
                        const SettingsDivider(),
                        SettingsWideTextField(
                          controller: _uuidCtrl,
                          label: 'UUID',
                        ),
                        const SettingsDivider(),
                        SettingsWideTextField(
                          controller: _intervalCtrl,
                          label: 'Adv Interval (ms)',
                          keyboardType: TextInputType.number,
                        ),
                        const SettingsDivider(),
                        SettingsNavRow(
                          title: 'Tx Power',
                          trailing: kMkgw3TxPowerLabels[_txPowerIndex],
                          onTap: () async {
                            final picked = await showBottomPicker(
                              context: context,
                              options: kMkgw3TxPowerLabels,
                              selectedIndex: _txPowerIndex,
                            );
                            if (picked != null) {
                              setState(() => _txPowerIndex = picked);
                            }
                          },
                        ),
                        const SettingsDivider(),
                        SettingsSliderRow(
                          label: 'RSSI @ 1m',
                          value: _rssi1m.toDouble().clamp(-100, 0),
                          min: -100,
                          max: 0,
                          suffix: '$_rssi1m dBm',
                          onChanged: (v) => setState(() => _rssi1m = v.round()),
                        ),
                        const SettingsDivider(),
                        SettingsSwitchRow(
                          label: 'Connectable',
                          value: _connectable,
                          onChanged: (v) => setState(() => _connectable = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
