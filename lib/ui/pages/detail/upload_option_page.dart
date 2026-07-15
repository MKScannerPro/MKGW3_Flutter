import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/provision_common.dart';
import 'detail_mqtt_common.dart';

class UploadOptionPage extends StatefulWidget {
  const UploadOptionPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<UploadOptionPage> createState() => _UploadOptionPageState();
}

class _UploadOptionPageState extends State<UploadOptionPage>
    with MqttDetailPageMixin<UploadOptionPage> {
  @override
  GatewayDevice get device => widget.device;

  bool _timestamp = false;
  bool _advData = false;
  bool _rspData = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(
        device,
        MqttMsgId.READ_MSG_ID_UPLOAD_DATA_OPTION,
      );
      if (!mounted) return;
      setState(() {
        _timestamp = readInt(data?['timestamp']) == 1;
        _advData = readInt(data?['adv_data']) == 1;
        _rspData = readInt(data?['rsp_data']) == 1;
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    final payload = <String, dynamic>{
      'timestamp': _timestamp ? 1 : 0,
      'adv_data': _advData ? 1 : 0,
    };
    if (!device.isV2) {
      payload['rsp_data'] = _rspData ? 1 : 0;
    }
    await saveWithFeedback(
      () => api.config(
        device,
        MqttMsgId.CONFIG_MSG_ID_UPLOAD_DATA_OPTION,
        payload,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Upload Data Option',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: Column(
                    children: [
                      SettingsSwitchRow(
                        label: 'Timestamp',
                        value: _timestamp,
                        onChanged: (v) => setState(() => _timestamp = v),
                      ),
                      const SettingsDivider(),
                      SettingsSwitchRow(
                        label: device.isV2
                            ? 'ADV data'
                            : 'RAW Data-Advertising',
                        value: _advData,
                        onChanged: (v) => setState(() => _advData = v),
                      ),
                      if (!device.isV2) ...[
                        const SettingsDivider(),
                        SettingsSwitchRow(
                          label: 'RAW Data-Response',
                          value: _rspData,
                          onChanged: (v) => setState(() => _rspData = v),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class UploadIntervalPage extends StatefulWidget {
  const UploadIntervalPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<UploadIntervalPage> createState() => _UploadIntervalPageState();
}

class _UploadIntervalPageState extends State<UploadIntervalPage>
    with MqttDetailPageMixin<UploadIntervalPage> {
  @override
  GatewayDevice get device => widget.device;

  final _intervalCtrl = TextEditingController();
  bool _loading = true;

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
    await loadWithFeedback(() async {
      final data = await api.read(
        device,
        MqttMsgId.READ_MSG_ID_UPLOAD_DATA_INTERVAL,
      );
      if (!mounted) return;
      setState(() {
        _intervalCtrl.text = readInt(data?['interval']).toString();
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_UPLOAD_DATA_INTERVAL, {
        'interval': int.tryParse(_intervalCtrl.text.trim()) ?? 0,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Upload Interval',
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
                    label: 'Interval (s)',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
    );
  }
}

class ScanModePage extends StatefulWidget {
  const ScanModePage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<ScanModePage> createState() => _ScanModePageState();
}

class _ScanModePageState extends State<ScanModePage>
    with MqttDetailPageMixin<ScanModePage> {
  @override
  GatewayDevice get device => widget.device;

  int _selected = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_SCAN_MODE);
      if (!mounted) return;
      setState(() {
        _selected = readInt(data?['scan_mode']).clamp(0, 1);
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_SCAN_MODE, {
        'scan_mode': _selected,
      }),
    );
  }

  Future<void> _pick() async {
    final picked = await showBottomPicker(
      context: context,
      options: scanModeOptions,
      selectedIndex: _selected,
    );
    if (picked != null) {
      setState(() => _selected = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Scan Mode',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsNavRow(
                    title: 'Scan Mode',
                    trailing: scanModeOptions[_selected],
                    onTap: _pick,
                  ),
                ),
              ],
            ),
    );
  }
}

class DataReportTimeoutPage extends StatefulWidget {
  const DataReportTimeoutPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<DataReportTimeoutPage> createState() => _DataReportTimeoutPageState();
}

class _DataReportTimeoutPageState extends State<DataReportTimeoutPage>
    with MqttDetailPageMixin<DataReportTimeoutPage> {
  @override
  GatewayDevice get device => widget.device;

  final _timeoutCtrl = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _timeoutCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(
        device,
        MqttMsgId.READ_MSG_ID_DATA_REPORT_TIMEOUT,
      );
      if (!mounted) return;
      setState(() {
        _timeoutCtrl.text = readInt(data?['timeout']).toString();
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    final timeout = int.tryParse(_timeoutCtrl.text.trim());
    if (timeout == null || timeout < 100 || timeout > 3000) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_DATA_REPORT_TIMEOUT, {
        'timeout': timeout,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Data Report Timeout',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsWideTextField(
                    controller: _timeoutCtrl,
                    label: 'Timeout',
                    hint: '100-3000，unit: ms',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
    );
  }
}
