import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mkgw3_flutter/ble/mkgw3.dart';

import '../../widgets/device_detail/settings_widgets.dart';
import 'ble_param_utils.dart';
import 'provision_common.dart';

class ScanAndUploadPage extends StatefulWidget {
  const ScanAndUploadPage({super.key, required this.session});

  final Mkgw3DeviceSession session;

  @override
  State<ScanAndUploadPage> createState() => _ScanAndUploadPageState();
}

class _ScanAndUploadPageState extends State<ScanAndUploadPage>
    with ProvisionDisconnectMixin<ScanAndUploadPage> {
  final _intervalCtrl = TextEditingController(text: '10');
  final _macCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();

  /// SeekBar progress 0~127, display dBm = progress - 127 (Android ScanAndUpload).
  double _rssiProgress = 0;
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
    _intervalCtrl.dispose();
    _macCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      await runProvisionTask(context, () async {
        final rssi = readS8(
          await readParam(widget.session, Mkgw3ParamsKey.filterRssi),
        );
        _rssiProgress = (rssi + 127).toDouble().clamp(0, 127);

        final macRules = parseMacRules(
          (await readParam(widget.session, Mkgw3ParamsKey.filterMacRules)).data,
        );
        if (macRules.isNotEmpty) {
          _macCtrl.text = macRules.first;
        }

        final nameRules = parseLengthPrefixedStrings(
          (await readParam(widget.session, Mkgw3ParamsKey.filterNameRules))
              .data,
        );
        if (nameRules.isNotEmpty) {
          _nameCtrl.text = nameRules.first;
        }

        final interval = readU32(
          await readParam(widget.session, Mkgw3ParamsKey.reportInterval),
        );
        _intervalCtrl.text = '$interval';
        if (mounted) setState(() => _loading = false);
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _validate() {
    final mac = _macCtrl.text.trim().replaceAll(RegExp(r'[:\-\s]'), '');
    if (mac.isNotEmpty && mac.length.isOdd) {
      showProvisionSnack(context, 'Para Error');
      return false;
    }
    if (mac.isNotEmpty && !RegExp(r'^[0-9a-fA-F]+$').hasMatch(mac)) {
      showProvisionSnack(context, 'Para Error');
      return false;
    }
    final interval = int.tryParse(_intervalCtrl.text.trim());
    if (interval == null || interval < 0 || interval > 86400) {
      showProvisionSnack(context, 'Para Error');
      return false;
    }
    return true;
  }

  Future<void> _save() async {
    if (!_validate()) return;

    final mac = _macCtrl.text.trim().replaceAll(RegExp(r'[:\-\s]'), '');
    final name = _nameCtrl.text.trim();
    final interval = int.parse(_intervalCtrl.text.trim());
    final rssi = _rssiProgress.round() - 127;
    final macs = mac.isEmpty ? <String>[] : [mac];
    final names = name.isEmpty ? <String>[] : [name];

    try {
      await runProvisionTask(context, () async {
        // Order matches Android ScanAndUploadKgw3Activity.onSave.
        final nameOk = await writeParam(
          widget.session,
          Mkgw3ParamsKey.filterNameRules,
          encodeLengthPrefixedStrings(names),
        );
        final macOk = await writeParam(
          widget.session,
          Mkgw3ParamsKey.filterMacRules,
          encodeMacRules(macs),
        );
        final intervalOk = await writeParam(
          widget.session,
          Mkgw3ParamsKey.reportInterval,
          Mkgw3ProtocolCodec.u32(interval),
        );
        final rssiOk = await writeParam(
          widget.session,
          Mkgw3ParamsKey.filterRssi,
          [rssi & 0xFF],
        );
        if (!nameOk || !macOk || !intervalOk || !rssiOk) {
          throw Mkgw3BleException('Setup failed!');
        }
        if (!mounted) return;
        showProvisionSnack(context, 'Setup succeed!');
        Navigator.of(context).pop(true);
      });
    } on Mkgw3BleException catch (e) {
      if (mounted) showProvisionSnack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Scan & Upload',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsSliderRow(
                    label: 'Filter by RSSI',
                    value: _rssiProgress,
                    min: 0,
                    max: 127,
                    suffix: '${_rssiProgress.round() - 127} dBm',
                    onChanged: (v) => setState(() => _rssiProgress = v),
                  ),
                ),
                SettingsCard(
                  child: SettingsWideTextField(
                    controller: _macCtrl,
                    label: 'Filter by MAC Address',
                    hint: '0~6 Bytes',
                    maxLength: 12,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[0-9a-fA-F]'),
                      ),
                    ],
                  ),
                ),
                SettingsCard(
                  child: SettingsWideTextField(
                    controller: _nameCtrl,
                    label: 'Filter by ADV Name',
                    hint: '0~20 Characters',
                    maxLength: 20,
                  ),
                ),
                SettingsCard(
                  child: SettingsWideTextField(
                    controller: _intervalCtrl,
                    label: 'Report Interval (s)',
                    hint: '0-86400',
                    keyboardType: TextInputType.number,
                    maxLength: 5,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
              ],
            ),
    );
  }
}
