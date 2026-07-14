import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/common_confirm_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/provision_common.dart';
import 'detail_mqtt_common.dart';
import 'modify_mqtt_page.dart';
import 'modify_network_v1_page.dart';
import 'modify_network_v2_page.dart';
import 'ota_page.dart';

class DeviceSettingPage extends StatefulWidget {
  const DeviceSettingPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<DeviceSettingPage> createState() => _DeviceSettingPageState();
}

class _DeviceSettingPageState extends State<DeviceSettingPage>
    with MqttDetailPageMixin<DeviceSettingPage> {
  @override
  GatewayDevice get device => widget.device;

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _renameDevice() async {
    final ctrl = TextEditingController(text: device.name);
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename Device'),
        content: TextField(
          controller: ctrl,
          maxLength: 20,
          decoration: const InputDecoration(hintText: 'Device name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final name = ctrl.text.trim();
    ctrl.dispose();
    if (saved != true || name.isEmpty || !mounted) return;
    final updated = device.copyWith(name: name);
    await controller.updateDevice(updated);
    setState(() {});
    showDetailSnack(context, 'Name updated');
  }

  Future<void> _reboot() async {
    final ok = await showCommonConfirmDialog(
      context: context,
      title: 'Reboot',
      message: 'Reboot this gateway?',
      confirmText: 'Reboot',
    );
    if (!ok || !mounted) return;
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_REBOOT, {}),
    );
  }

  Future<void> _factoryReset() async {
    final ok = await showCommonConfirmDialog(
      context: context,
      title: 'Factory Reset',
      message: 'Factory reset will remove device data. Continue?',
      confirmText: 'Reset',
    );
    if (!ok || !mounted) return;
    final success = await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_RESET, {}),
      successMessage: 'Factory reset succeed',
    );
    if (success && mounted) {
      await controller.removeDevice(device.mac);
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Device Setting',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: SettingsNavRow(
              title: 'Device Name',
              trailing: device.name.isNotEmpty ? device.name : device.mac,
              onTap: _renameDevice,
            ),
          ),
          SettingsCard(
            child: Column(
              children: [
                SettingsNavRow(
                  title: 'LED Indicator',
                  onTap: () => _open(IndicatorSettingPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'System Time / NTP',
                  onTap: () => _open(SystemTimePage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'OTA',
                  onTap: () => _open(OtaPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'Device Info',
                  onTap: () => _open(RemoteDeviceInfoPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'Network Report Interval',
                  onTap: () =>
                      _open(NetworkReportIntervalPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'Communicate Timeout',
                  onTap: () =>
                      _open(CommunicateTimeoutPage(device: device)),
                ),
                if (!device.isV2) ...[
                  const SettingsDivider(),
                  SettingsNavRow(
                    title: 'Reconnect Timeout',
                    onTap: () =>
                        _open(ReconnectTimeoutPage(device: device)),
                  ),
                  const SettingsDivider(),
                  SettingsNavRow(
                    title: 'Advertise iBeacon',
                    onTap: () =>
                        _open(RemoteAdvIBeaconPage(device: device)),
                  ),
                ] else ...[
                  const SettingsDivider(),
                  SettingsNavRow(
                    title: 'Adv Settings',
                    onTap: () => _open(RemoteAdvSettingsPage(device: device)),
                  ),
                ],
              ],
            ),
          ),
          SettingsCard(
            child: Column(
              children: [
                SettingsNavRow(
                  title: 'Modify MQTT',
                  onTap: () => _open(ModifyMqttPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'Modify Network',
                  onTap: () => _open(
                    device.isV2
                        ? ModifyNetworkV2Page(device: device)
                        : ModifyNetworkV1Page(device: device),
                  ),
                ),
              ],
            ),
          ),
          SettingsCard(
            child: Column(
              children: [
                SettingsNavRow(title: 'Reboot', onTap: _reboot),
                const SettingsDivider(),
                SettingsNavRow(title: 'Factory Reset', onTap: _factoryReset),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class IndicatorSettingPage extends StatefulWidget {
  const IndicatorSettingPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  State<IndicatorSettingPage> createState() => _IndicatorSettingPageState();
}

class _IndicatorSettingPageState extends State<IndicatorSettingPage>
    with MqttDetailPageMixin<IndicatorSettingPage> {
  @override
  GatewayDevice get device => widget.device;

  bool _netLed = false;
  bool _sysLed = false;
  bool _serverLed = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_INDICATOR_STATUS);
      if (!mounted) return;
      setState(() {
        _netLed = readInt(data?['net_led']) == 1;
        _sysLed = readInt(data?['sys_led']) == 1;
        _serverLed = readInt(data?['server_led']) == 1;
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_INDICATOR_STATUS, {
        'net_led': _netLed ? 1 : 0,
        'sys_led': _sysLed ? 1 : 0,
        'server_led': _serverLed ? 1 : 0,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'LED Indicator',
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
                        label: 'Network LED',
                        value: _netLed,
                        onChanged: (v) => setState(() => _netLed = v),
                      ),
                      const SettingsDivider(),
                      SettingsSwitchRow(
                        label: 'System LED',
                        value: _sysLed,
                        onChanged: (v) => setState(() => _sysLed = v),
                      ),
                      const SettingsDivider(),
                      SettingsSwitchRow(
                        label: 'Server LED',
                        value: _serverLed,
                        onChanged: (v) => setState(() => _serverLed = v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class SystemTimePage extends StatefulWidget {
  const SystemTimePage({super.key, required this.device});
  final GatewayDevice device;

  @override
  State<SystemTimePage> createState() => _SystemTimePageState();
}

class _SystemTimePageState extends State<SystemTimePage>
    with MqttDetailPageMixin<SystemTimePage> {
  @override
  GatewayDevice get device => widget.device;

  final _ntpCtrl = TextEditingController();
  final _timeCtrl = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _ntpCtrl.dispose();
    _timeCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final ntp = await api.read(device, MqttMsgId.READ_MSG_ID_NTP_SERVER);
      final time = await api.read(device, MqttMsgId.READ_MSG_ID_SYSTEM_TIME);
      if (!mounted) return;
      setState(() {
        _ntpCtrl.text = readString(ntp?['ntp_server']);
        _timeCtrl.text = readString(time?['time']);
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _saveNtp() async {
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_NTP_SERVER, {
        'ntp_server': _ntpCtrl.text.trim(),
      }),
    );
  }

  Future<void> _syncTime() async {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_SYSTEM_TIME, {
        'time': now,
      }),
      successMessage: 'Time synced',
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'System Time',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsWideTextField(
                    controller: _ntpCtrl,
                    label: 'NTP Server',
                  ),
                ),
                SettingsCard(
                  child: BlueValueButton(text: 'Save NTP', onTap: _saveNtp),
                ),
                SettingsCard(
                  child: SettingsWideTextField(
                    controller: _timeCtrl,
                    label: 'Current Time (unix)',
                  ),
                ),
                SettingsCard(
                  child: BlueValueButton(text: 'Sync Now', onTap: _syncTime),
                ),
              ],
            ),
    );
  }
}

class RemoteDeviceInfoPage extends StatefulWidget {
  const RemoteDeviceInfoPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  State<RemoteDeviceInfoPage> createState() => _RemoteDeviceInfoPageState();
}

class _RemoteDeviceInfoPageState extends State<RemoteDeviceInfoPage>
    with MqttDetailPageMixin<RemoteDeviceInfoPage> {
  @override
  GatewayDevice get device => widget.device;

  Map<String, dynamic> _info = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_DEVICE_INFO);
      if (!mounted) return;
      setState(() {
        _info = data ?? {};
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Device Info',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _info.entries
                        .map(
                          (e) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text('${e.key}: ${e.value}'),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
    );
  }
}

class NetworkReportIntervalPage extends StatefulWidget {
  const NetworkReportIntervalPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  State<NetworkReportIntervalPage> createState() =>
      _NetworkReportIntervalPageState();
}

class _NetworkReportIntervalPageState extends State<NetworkReportIntervalPage>
    with MqttDetailPageMixin<NetworkReportIntervalPage> {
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
        MqttMsgId.READ_MSG_ID_NETWORK_REPORT_INTERVAL,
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
      () => api.config(
        device,
        MqttMsgId.CONFIG_MSG_ID_NETWORK_REPORT_INTERVAL,
        {'interval': int.tryParse(_intervalCtrl.text.trim()) ?? 0},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Network Report Interval',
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

class CommunicateTimeoutPage extends StatefulWidget {
  const CommunicateTimeoutPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  State<CommunicateTimeoutPage> createState() =>
      _CommunicateTimeoutPageState();
}

class _CommunicateTimeoutPageState extends State<CommunicateTimeoutPage>
    with MqttDetailPageMixin<CommunicateTimeoutPage> {
  @override
  GatewayDevice get device => widget.device;

  final _timeoutCtrl = TextEditingController();
  bool _loading = true;

  int get _readId => device.isV2
      ? MqttMsgId.READ_MSG_ID_BLE_CONNECT_TIMEOUT
      : MqttMsgId.READ_MSG_ID_COMMUNICATION_TIMEOUT;

  int get _configId => device.isV2
      ? MqttMsgId.CONFIG_MSG_ID_BLE_CONNECT_TIMEOUT
      : MqttMsgId.CONFIG_MSG_ID_COMMUNICATION_TIMEOUT;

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
      final data = await api.read(device, _readId);
      if (!mounted) return;
      setState(() {
        _timeoutCtrl.text = readInt(data?['timeout']).toString();
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    await saveWithFeedback(
      () => api.config(device, _configId, {
        'timeout': int.tryParse(_timeoutCtrl.text.trim()) ?? 0,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Communicate Timeout',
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
                    label: 'Timeout (s)',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
    );
  }
}

class ReconnectTimeoutPage extends StatefulWidget {
  const ReconnectTimeoutPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  State<ReconnectTimeoutPage> createState() => _ReconnectTimeoutPageState();
}

class _ReconnectTimeoutPageState extends State<ReconnectTimeoutPage>
    with MqttDetailPageMixin<ReconnectTimeoutPage> {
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
        MqttMsgId.READ_MSG_ID_RECONNECT_TIMEOUT,
      );
      if (!mounted) return;
      setState(() {
        _timeoutCtrl.text = readInt(data?['timeout']).toString();
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_RECONNECT_TIMEOUT, {
        'timeout': int.tryParse(_timeoutCtrl.text.trim()) ?? 0,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Reconnect Timeout',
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
                    label: 'Timeout (s)',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
    );
  }
}

class RemoteAdvIBeaconPage extends StatefulWidget {
  const RemoteAdvIBeaconPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  State<RemoteAdvIBeaconPage> createState() => _RemoteAdvIBeaconPageState();
}

class _RemoteAdvIBeaconPageState extends State<RemoteAdvIBeaconPage>
    with MqttDetailPageMixin<RemoteAdvIBeaconPage> {
  @override
  GatewayDevice get device => widget.device;

  bool _enable = false;
  final _uuidCtrl = TextEditingController();
  final _majorCtrl = TextEditingController();
  final _minorCtrl = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _uuidCtrl.dispose();
    _majorCtrl.dispose();
    _minorCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_ADV_STATE);
      if (!mounted) return;
      setState(() {
        _enable = readInt(data?['ibeacon_en']) == 1;
        _uuidCtrl.text = readString(data?['uuid']);
        _majorCtrl.text = readInt(data?['major']).toString();
        _minorCtrl.text = readInt(data?['minor']).toString();
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_BEACON_PARAMS, {
        'ibeacon_en': _enable ? 1 : 0,
        'uuid': _uuidCtrl.text.trim(),
        'major': int.tryParse(_majorCtrl.text.trim()) ?? 0,
        'minor': int.tryParse(_minorCtrl.text.trim()) ?? 0,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Advertise iBeacon',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsSwitchRow(
                    label: 'Enable',
                    value: _enable,
                    onChanged: (v) => setState(() => _enable = v),
                  ),
                ),
                SettingsCard(
                  child: Column(
                    children: [
                      SettingsWideTextField(
                        controller: _uuidCtrl,
                        label: 'UUID',
                      ),
                      const SettingsDivider(),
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
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class RemoteAdvSettingsPage extends StatefulWidget {
  const RemoteAdvSettingsPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  State<RemoteAdvSettingsPage> createState() => _RemoteAdvSettingsPageState();
}

class _RemoteAdvSettingsPageState extends State<RemoteAdvSettingsPage>
    with MqttDetailPageMixin<RemoteAdvSettingsPage> {
  @override
  GatewayDevice get device => widget.device;

  bool _enable = false;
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
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_BEACON_PARAMS);
      if (!mounted) return;
      setState(() {
        _enable = readInt(data?['adv_en']) == 1;
        _intervalCtrl.text = readInt(data?['adv_interval']).toString();
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_BEACON_PARAMS, {
        'adv_en': _enable ? 1 : 0,
        'adv_interval': int.tryParse(_intervalCtrl.text.trim()) ?? 0,
      }),
    );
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
                    label: 'Enable',
                    value: _enable,
                    onChanged: (v) => setState(() => _enable = v),
                  ),
                ),
                SettingsCard(
                  child: SettingsWideTextField(
                    controller: _intervalCtrl,
                    label: 'Interval (ms)',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
    );
  }
}
