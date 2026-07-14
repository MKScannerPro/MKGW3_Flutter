import 'package:flutter/material.dart';
import 'package:mkgw3_flutter/ble/mkgw3.dart';
import 'package:mkgw3_flutter/ble/mkgw3_params_key.dart';

import '../../widgets/device_detail/settings_widgets.dart';
import 'ble_param_utils.dart';
import 'provision_common.dart';

class ScannerFilterPage extends StatefulWidget {
  const ScannerFilterPage({super.key, required this.session});

  final Mkgw3DeviceSession session;

  @override
  State<ScannerFilterPage> createState() => _ScannerFilterPageState();
}

class _ScannerFilterPageState extends State<ScannerFilterPage>
    with ProvisionDisconnectMixin<ScannerFilterPage> {
  double _rssi = -127;
  int _relationship = 7;
  final _macCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _relationshipCtrl = TextEditingController(text: '7');
  final List<String> _macRules = [];
  final List<String> _nameRules = [];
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
    _macCtrl.dispose();
    _nameCtrl.dispose();
    _relationshipCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      await runProvisionTask(context, () async {
        final rssi = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.filterRssi),
        );
        _rssi = (rssi + 127).toDouble().clamp(0, 127);
        _relationship = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.filterRelationship),
        );
        _relationshipCtrl.text = '$_relationship';
        _macRules
          ..clear()
          ..addAll(
            parseMacRules(
              (await readParam(widget.session, Mkgw3ParamsKey.filterMacRules))
                  .data,
            ),
          );
        _nameRules
          ..clear()
          ..addAll(
            parseLengthPrefixedStrings(
              (await readParam(
                widget.session,
                Mkgw3ParamsKey.filterNameRules,
              ))
                  .data,
            ),
          );
        if (_macRules.isNotEmpty) _macCtrl.text = _macRules.first;
        if (_nameRules.isNotEmpty) _nameCtrl.text = _nameRules.first;
        if (mounted) setState(() => _loading = false);
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final mac = _macCtrl.text.trim().replaceAll(':', '');
    final macs = mac.isEmpty ? <String>[] : [mac];
    final name = _nameCtrl.text.trim();
    final names = name.isEmpty ? <String>[] : [name];
    final rssi = _rssi.round() - 127;
    _relationship = int.tryParse(_relationshipCtrl.text.trim()) ?? 7;

    try {
      await runProvisionTask(context, () async {
        final results = await Future.wait([
          writeParam(widget.session, Mkgw3ParamsKey.filterRssi, [rssi & 0xFF]),
          writeParam(
            widget.session,
            Mkgw3ParamsKey.filterRelationship,
            [_relationship],
          ),
          writeParam(
            widget.session,
            Mkgw3ParamsKey.filterMacRules,
            encodeMacRules(macs),
          ),
          writeParam(
            widget.session,
            Mkgw3ParamsKey.filterNameRules,
            encodeLengthPrefixedStrings(names),
          ),
        ]);
        if (results.any((ok) => !ok)) {
          throw Mkgw3BleException('Filter setup failed');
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
      title: 'Scanner Filter',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsSliderRow(
                    label: 'RSSI Filter',
                    value: _rssi,
                    min: 0,
                    max: 127,
                    suffix: '${_rssi.round() - 127} dBm',
                    onChanged: (v) => setState(() => _rssi = v),
                  ),
                ),
                SettingsCard(
                  child: SettingsWideTextField(
                    controller: _relationshipCtrl,
                    label: 'Relationship',
                    keyboardType: TextInputType.number,
                  ),
                ),
                SettingsCard(
                  child: Column(
                    children: [
                      SettingsWideTextField(
                        controller: _macCtrl,
                        label: 'MAC Rule (hex)',
                        hint: 'AABBCCDDEEFF',
                      ),
                      const SettingsDivider(),
                      SettingsWideTextField(
                        controller: _nameCtrl,
                        label: 'Name Rule',
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
