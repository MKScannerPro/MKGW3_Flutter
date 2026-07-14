import 'package:flutter/material.dart';
import 'package:mkgw3_flutter/ble/mkgw3.dart';
import 'package:mkgw3_flutter/ble/mkgw3_params_key.dart';

import '../../theme/device_detail_theme.dart';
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
  double _rssi = -127;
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
    super.dispose();
  }

  Future<void> _load() async {
    try {
      await runProvisionTask(context, () async {
        final rssi = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.filterRssi),
        );
        _rssi = (rssi + 127).toDouble().clamp(0, 127);
        final interval = readU16(
          await readParam(widget.session, Mkgw3ParamsKey.reportInterval),
        );
        if (interval > 0) {
          _intervalCtrl.text = '$interval';
        }
        if (mounted) setState(() => _loading = false);
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final interval = int.tryParse(_intervalCtrl.text.trim());
    if (interval == null || interval <= 0 || interval > 86400) {
      showProvisionSnack(context, 'Invalid report interval');
      return;
    }
    final rssi = _rssi.round() - 127;

    try {
      await runProvisionTask(context, () async {
        final results = await Future.wait([
          writeParam(
            widget.session,
            Mkgw3ParamsKey.reportInterval,
            [(interval >> 8) & 0xFF, interval & 0xFF],
          ),
          writeParam(widget.session, Mkgw3ParamsKey.filterRssi, [rssi & 0xFF]),
        ]);
        if (results.any((ok) => !ok)) {
          throw Mkgw3BleException('Setup failed');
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
      title: 'Scan & Upload',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsWideTextField(
                    controller: _intervalCtrl,
                    label: 'Report Interval (s)',
                    keyboardType: TextInputType.number,
                  ),
                ),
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
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Text(
                    'More filters can be configured after the device is online.',
                    style: TextStyle(
                      fontSize: 13,
                      color: DeviceDetailTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
