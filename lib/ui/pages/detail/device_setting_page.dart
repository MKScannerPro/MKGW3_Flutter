import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../theme/device_detail_theme.dart';
import '../../widgets/common_confirm_dialog.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/ble_param_utils.dart' show buildTimezoneLabels, kMkgw3TxPowerLabels;
import '../add/provision_common.dart';
import 'detail_mqtt_common.dart';
import 'modify_mqtt_page.dart';
import 'modify_network_v1_page.dart';
import 'modify_network_v2_page.dart';
import 'ota_page.dart';
import 'upload_option_page.dart';

/// Gateway Settings hub — mirrors Android [DeviceSettingKgw3Activity].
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
        title: const Text('Modify Device Name'),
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
    if (!mounted) return;
    setState(() {});
    showDetailSnack(context, 'Name updated');
  }

  Future<void> _reboot() async {
    final ok = await showCommonConfirmDialog(
      context: context,
      title: 'Reboot Device',
      message: 'Please confirm again whether to\nreboot the device',
      confirmText: 'Confirm',
    );
    if (!ok || !mounted) return;
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_REBOOT, {'reset': 0}),
    );
  }

  Future<void> _factoryReset() async {
    final ok = await showCommonConfirmDialog(
      context: context,
      title: 'Reset Device',
      message:
          'After reset,the device will be removed  from the device list,and relevant data will be totally cleared.',
      confirmText: 'Confirm',
    );
    if (!ok || !mounted) return;
    final success = await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_RESET, {
        'factory_reset': 0,
      }),
    );
    if (success && mounted) {
      await controller.removeDevice(device.mac);
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Settings',
      actions: [
        IconButton(
          icon: const Icon(Icons.edit, color: Colors.white),
          onPressed: _renameDevice,
        ),
      ],
      body: ListView(
        children: [
          _SettingsNavRow(
            title: 'Indicator settings',
            onTap: () => _open(IndicatorSettingPage(device: device)),
          ),
          const _SettingsDivider(),
          _SettingsNavRow(
            title: 'Network status report interval',
            onTap: () => _open(NetworkReportIntervalPage(device: device)),
          ),
          if (!device.isV2) ...[
            const _SettingsDivider(),
            _SettingsNavRow(
              title: 'Reconnect timeout',
              onTap: () => _open(ReconnectTimeoutPage(device: device)),
            ),
          ],
          const _SettingsDivider(),
          _SettingsNavRow(
            title: 'Communicate timeout',
            onTap: () => _open(CommunicateTimeoutPage(device: device)),
          ),
          if (!device.isV2) ...[
            const _SettingsDivider(),
            _SettingsNavRow(
              title: 'Data report timeout',
              onTap: () => _open(DataReportTimeoutPage(device: device)),
            ),
          ],
          const _SettingsDivider(),
          _SettingsNavRow(
            title: 'System time',
            onTap: () => _open(SystemTimePage(device: device)),
          ),
          if (!device.isV2) ...[
            const _SettingsDivider(),
            _SettingsNavRow(
              title: 'Advertise iBeacon',
              onTap: () => _open(RemoteAdvIBeaconPage(device: device)),
            ),
          ] else ...[
            const _SettingsDivider(),
            _SettingsNavRow(
              title: 'Advertise settings',
              onTap: () => _open(RemoteAdvSettingsPage(device: device)),
            ),
          ],
          const SizedBox(height: 12),
          _SettingsNavRow(
            title: 'OTA',
            onTap: () => _open(OtaPage(device: device)),
          ),
          const _SettingsDivider(),
          _SettingsNavRow(
            title: 'Modify network settings',
            onTap: () => _open(ModifySettingsHubPage(device: device)),
          ),
          const SizedBox(height: 10),
          _SettingsNavRow(
            title: 'More device information',
            onTap: () => _open(RemoteDeviceInfoPage(device: device)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(53, 30, 53, 0),
            child: BlueValueButton(text: 'Reboot', onTap: _reboot),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(53, 30, 53, 20),
            child: BlueValueButton(text: 'Reset Device', onTap: _factoryReset),
          ),
        ],
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: DeviceDetailTheme.divider);
  }
}

class _SettingsNavRow extends StatelessWidget {
  const _SettingsNavRow({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 50,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      color: DeviceDetailTheme.textPrimary,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: DeviceDetailTheme.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  color: DeviceDetailTheme.textPrimary,
                ),
              ),
            ),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 15,
                  color: DeviceDetailTheme.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Indicator ───────────────────────────────────────────────────────────────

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

  bool _sysLed = false;
  bool _netLed = false;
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
        _sysLed = readInt(data?['sys_led']) == 1;
        _netLed = readInt(data?['net_led']) == 1;
        _serverLed = readInt(data?['server_led']) == 1;
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_INDICATOR_STATUS, {
        'sys_led': _sysLed ? 1 : 0,
        'net_led': _netLed ? 1 : 0,
        'server_led': _serverLed ? 1 : 0,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Indicator settings',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Material(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: SettingsSwitchRow(
                      label: 'System indicator',
                      value: _sysLed,
                      onChanged: (v) => setState(() => _sysLed = v),
                    ),
                  ),
                ),
                const _SettingsDivider(),
                Material(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: SettingsSwitchRow(
                      label: 'Network indicator',
                      value: _netLed,
                      onChanged: (v) => setState(() => _netLed = v),
                    ),
                  ),
                ),
                const _SettingsDivider(),
                Material(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: SettingsSwitchRow(
                      label: 'Server indicator',
                      value: _serverLed,
                      onChanged: (v) => setState(() => _serverLed = v),
                    ),
                  ),
                ),
                const _SettingsDivider(),
              ],
            ),
    );
  }
}

// ─── System time ─────────────────────────────────────────────────────────────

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

  late final List<String> _timezones;
  int _timezoneIndex = 24;
  int _timestamp = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _timezones = buildTimezoneLabels();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_SYSTEM_TIME);
      if (!mounted) return;
      setState(() {
        _timestamp = readInt(data?['timestamp']);
        final tz = readInt(data?['timezone']);
        _timezoneIndex = (tz + 24).clamp(0, _timezones.length - 1);
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  String get _deviceTimeLabel {
    if (_timestamp <= 0) return 'Device time: --';
    final zone = _timezones[_timezoneIndex];
    final dt = DateTime.fromMillisecondsSinceEpoch(
      _timestamp * 1000,
      isUtc: true,
    );
    // Display using half-hour offset encoded in timezone index.
    final offsetHalfHours = _timezoneIndex - 24;
    final local = dt.add(Duration(minutes: offsetHalfHours * 30));
    final y = local.year;
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    final sec = local.second.toString().padLeft(2, '0');
    return 'Device time:$y-$m-$d $h:$min:$sec $zone';
  }

  Future<void> _syncFromPhone() async {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final ok = await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_SYSTEM_TIME, {
        'timestamp': now,
        'timezone': _timezoneIndex - 24,
      }),
    );
    if (ok && mounted) {
      await _load();
    }
  }

  Future<void> _pickTimezone() async {
    final picked = await showBottomPicker(
      context: context,
      options: _timezones,
      selectedIndex: _timezoneIndex,
    );
    if (picked == null) return;
    setState(() => _timezoneIndex = picked);
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final ok = await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_SYSTEM_TIME, {
        'timestamp': now,
        'timezone': _timezoneIndex - 24,
      }),
    );
    if (ok && mounted) {
      await _load();
    }
  }

  Future<void> _openNtp() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SyncTimeFromNtpPage(device: device),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'System time',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                _SettingsNavRow(
                  title: 'Sync Time From NTP',
                  onTap: _openNtp,
                ),
                const SizedBox(height: 10),
                SettingsCard(
                  child: SettingsLabelRow(
                    label: 'Sync Time From Phone',
                    child: BlueValueButton(
                      text: 'Sync',
                      minWidth: 150,
                      onTap: _syncFromPhone,
                    ),
                  ),
                ),
                SettingsCard(
                  child: SettingsLabelRow(
                    label: 'TimeZone',
                    child: BlueValueButton(
                      text: _timezones[_timezoneIndex],
                      minWidth: 150,
                      onTap: _pickTimezone,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 20),
                  child: Text(
                    _deviceTimeLabel,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      color: DeviceDetailTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class SyncTimeFromNtpPage extends StatefulWidget {
  const SyncTimeFromNtpPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  State<SyncTimeFromNtpPage> createState() => _SyncTimeFromNtpPageState();
}

class _SyncTimeFromNtpPageState extends State<SyncTimeFromNtpPage>
    with MqttDetailPageMixin<SyncTimeFromNtpPage> {
  @override
  GatewayDevice get device => widget.device;

  bool _enable = false;
  final _serverCtrl = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _serverCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_NTP_SERVER);
      if (!mounted) return;
      setState(() {
        _enable = readInt(data?['switch_value']) == 1;
        _serverCtrl.text = readString(data?['server']);
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    final server = _serverCtrl.text.trim();
    if (server.length > 64) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_NTP_SERVER, {
        'switch_value': _enable ? 1 : 0,
        'server': server,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Sync Time From NTP',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsSwitchRow(
                    label: 'Sync Switch',
                    value: _enable,
                    onChanged: (v) => setState(() => _enable = v),
                  ),
                ),
                SettingsCard(
                  child: SettingsWideTextField(
                    controller: _serverCtrl,
                    label: 'NTP Server',
                    hint: '0~64 Characters',
                    maxLength: 64,
                  ),
                ),
              ],
            ),
    );
  }
}

// ─── Device info ─────────────────────────────────────────────────────────────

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

  String _v(String key) => readString(_info[key]);

  @override
  Widget build(BuildContext context) {
    final rows = <({String label, String value})>[
      (label: 'Device name', value: _v('device_name')),
      (label: 'Product model', value: _v('product_model')),
      (label: 'Manufacturer', value: _v('company_name')),
      (label: 'Hardware version', value: _v('hardware_version')),
      (label: 'Software version', value: _v('software_version')),
      (label: 'WIFI Firmware version', value: _v('firmware_version')),
      if (device.isV2)
        (label: 'BLE Firmware version', value: _v('sl_ble_version')),
      (label: 'WIFI MAC', value: formatMac(device.mac)),
      (label: 'Ethernet MAC', value: formatMac(_v('eth_mac'))),
      (label: 'BLE MAC', value: formatMac(_v('ble_mac'))),
    ];

    return DetailScaffold(
      title: 'Device information',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const _SettingsDivider(),
                  Material(
                    color: Colors.white,
                    child: _InfoRow(label: rows[i].label, value: rows[i].value),
                  ),
                ],
                const _SettingsDivider(),
              ],
            ),
    );
  }
}

// ─── Network report interval ─────────────────────────────────────────────────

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
        _intervalCtrl.text = readInt(data?['report_interval']).toString();
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    final interval = int.tryParse(_intervalCtrl.text.trim());
    if (interval == null ||
        !(interval == 0 || (interval >= 30 && interval <= 86400))) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    await saveWithFeedback(
      () => api.config(
        device,
        MqttMsgId.CONFIG_MSG_ID_NETWORK_REPORT_INTERVAL,
        {'report_interval': interval},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Network status report interval',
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
                    label: 'Interval',
                    hint: '0 or 30-86400,unit: second',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
    );
  }
}

// ─── Communicate timeout ─────────────────────────────────────────────────────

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
    final timeout = int.tryParse(_timeoutCtrl.text.trim());
    if (timeout == null || timeout < 0 || timeout > 60) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    await saveWithFeedback(
      () => api.config(device, _configId, {'timeout': timeout}),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Communicate timeout',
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
                    hint: '0-60，unit: minute',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
    );
  }
}

// ─── Reconnect timeout ───────────────────────────────────────────────────────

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
    final timeout = int.tryParse(_timeoutCtrl.text.trim());
    if (timeout == null || timeout < 0 || timeout > 1440) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_RECONNECT_TIMEOUT, {
        'timeout': timeout,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Reconnect timeout',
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
                    hint: '0-1440, unit: minute',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
    );
  }
}

// ─── Advertise iBeacon (V1) ──────────────────────────────────────────────────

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
  int _txPowerIndex = 0;
  final _uuidCtrl = TextEditingController();
  final _majorCtrl = TextEditingController();
  final _minorCtrl = TextEditingController();
  final _intervalCtrl = TextEditingController();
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
    _intervalCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_BEACON_PARAMS);
      if (!mounted) return;
      setState(() {
        _enable = readInt(data?['switch_value']) == 1;
        _uuidCtrl.text = readString(data?['uuid']);
        _majorCtrl.text = readInt(data?['major']).toString();
        _minorCtrl.text = readInt(data?['minor']).toString();
        _intervalCtrl.text = readInt(data?['adv_interval']).toString();
        _txPowerIndex = readInt(data?['tx_power'])
            .clamp(0, kMkgw3TxPowerLabels.length - 1);
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _pickTxPower() async {
    final picked = await showBottomPicker(
      context: context,
      options: kMkgw3TxPowerLabels,
      selectedIndex: _txPowerIndex,
    );
    if (picked != null) {
      setState(() => _txPowerIndex = picked);
    }
  }

  Future<void> _save() async {
    final major = int.tryParse(_majorCtrl.text.trim());
    final minor = int.tryParse(_minorCtrl.text.trim());
    final interval = int.tryParse(_intervalCtrl.text.trim());
    final uuid = _uuidCtrl.text.trim();
    if (major == null ||
        minor == null ||
        interval == null ||
        major < 0 ||
        major > 65535 ||
        minor < 0 ||
        minor > 65535 ||
        interval < 1 ||
        interval > 100 ||
        uuid.length != 32) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_BEACON_PARAMS, {
        'switch_value': _enable ? 1 : 0,
        'major': major,
        'minor': minor,
        'uuid': uuid,
        'adv_interval': interval,
        'tx_power': _txPowerIndex,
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
                    label: 'Advertise iBeacon',
                    value: _enable,
                    onChanged: (v) => setState(() => _enable = v),
                  ),
                ),
                if (_enable)
                  SettingsCard(
                    child: Column(
                      children: [
                        SettingsWideTextField(
                          controller: _majorCtrl,
                          label: 'Major',
                          hint: '0~65535',
                          keyboardType: TextInputType.number,
                          maxLength: 5,
                        ),
                        const SettingsDivider(),
                        SettingsWideTextField(
                          controller: _minorCtrl,
                          label: 'Minor',
                          hint: '0~65535',
                          keyboardType: TextInputType.number,
                          maxLength: 5,
                        ),
                        const SettingsDivider(),
                        SettingsWideTextField(
                          controller: _uuidCtrl,
                          label: 'UUID',
                          hint: '16 Bytes',
                          maxLength: 32,
                        ),
                        const SettingsDivider(),
                        SettingsWideTextField(
                          controller: _intervalCtrl,
                          label: 'ADV interval',
                          hint: '1-100  x 100ms',
                          keyboardType: TextInputType.number,
                          maxLength: 3,
                        ),
                        const SettingsDivider(),
                        SettingsNavRow(
                          title: 'Tx Power',
                          trailing: kMkgw3TxPowerLabels[_txPowerIndex],
                          onTap: _pickTxPower,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

// ─── Advertise settings (V2) ─────────────────────────────────────────────────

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
  bool _connectable = false;
  int _txPowerIndex = 0;
  double _rssi1m = -59;
  final _uuidCtrl = TextEditingController();
  final _majorCtrl = TextEditingController();
  final _minorCtrl = TextEditingController();
  final _intervalCtrl = TextEditingController();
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
    _intervalCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_BEACON_PARAMS);
      if (!mounted) return;
      setState(() {
        _enable = readInt(data?['switch_value']) == 1;
        _uuidCtrl.text = readString(data?['uuid']);
        _majorCtrl.text = readInt(data?['major']).toString();
        _minorCtrl.text = readInt(data?['minor']).toString();
        _intervalCtrl.text = readInt(data?['adv_interval']).toString();
        _txPowerIndex = readInt(data?['tx_power'])
            .clamp(0, kMkgw3TxPowerLabels.length - 1);
        _rssi1m = readInt(data?['rssi_1m'], defaultValue: -59).toDouble();
        _connectable = readInt(data?['connectable']) == 1;
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _pickTxPower() async {
    final picked = await showBottomPicker(
      context: context,
      options: kMkgw3TxPowerLabels,
      selectedIndex: _txPowerIndex,
    );
    if (picked != null) {
      setState(() => _txPowerIndex = picked);
    }
  }

  Future<void> _save() async {
    final major = int.tryParse(_majorCtrl.text.trim());
    final minor = int.tryParse(_minorCtrl.text.trim());
    final interval = int.tryParse(_intervalCtrl.text.trim());
    final uuid = _uuidCtrl.text.trim();
    if (major == null ||
        minor == null ||
        interval == null ||
        major < 0 ||
        major > 65535 ||
        minor < 0 ||
        minor > 65535 ||
        interval < 1 ||
        interval > 100 ||
        uuid.length != 32) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_BEACON_PARAMS, {
        'switch_value': _enable ? 1 : 0,
        'major': major,
        'minor': minor,
        'uuid': uuid,
        'adv_interval': interval,
        'tx_power': _txPowerIndex,
        'rssi_1m': _rssi1m.round(),
        'connectable': _connectable ? 1 : 0,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Advertise settings',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsSwitchRow(
                    label: 'Advertise iBeacon',
                    value: _enable,
                    onChanged: (v) => setState(() => _enable = v),
                  ),
                ),
                if (_enable)
                  SettingsCard(
                    child: Column(
                      children: [
                        SettingsWideTextField(
                          controller: _majorCtrl,
                          label: 'Major',
                          hint: '0~65535',
                          keyboardType: TextInputType.number,
                          maxLength: 5,
                        ),
                        const SettingsDivider(),
                        SettingsWideTextField(
                          controller: _minorCtrl,
                          label: 'Minor',
                          hint: '0~65535',
                          keyboardType: TextInputType.number,
                          maxLength: 5,
                        ),
                        const SettingsDivider(),
                        SettingsWideTextField(
                          controller: _uuidCtrl,
                          label: 'UUID',
                          hint: '16 Bytes',
                          maxLength: 32,
                        ),
                        const SettingsDivider(),
                        SettingsSliderRow(
                          label: 'RSSI@1m',
                          value: _rssi1m,
                          min: -100,
                          max: 0,
                          suffix: '${_rssi1m.round()}dBm',
                          onChanged: (v) => setState(() => _rssi1m = v),
                        ),
                        const SettingsDivider(),
                        SettingsWideTextField(
                          controller: _intervalCtrl,
                          label: 'ADV interval',
                          hint: '1-100  x 100ms',
                          keyboardType: TextInputType.number,
                          maxLength: 3,
                        ),
                        const SettingsDivider(),
                        SettingsNavRow(
                          title: 'Tx Power',
                          trailing: kMkgw3TxPowerLabels[_txPowerIndex],
                          onTap: _pickTxPower,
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
            ),
    );
  }
}

// ─── Modify network settings hub ─────────────────────────────────────────────

class ModifySettingsHubPage extends StatefulWidget {
  const ModifySettingsHubPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  State<ModifySettingsHubPage> createState() => _ModifySettingsHubPageState();
}

class _ModifySettingsHubPageState extends State<ModifySettingsHubPage>
    with MqttDetailPageMixin<ModifySettingsHubPage> {
  @override
  GatewayDevice get device => widget.device;

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _connect() async {
    final ok = await showCommonConfirmDialog(
      context: context,
      title: 'Connect',
      message: 'Please confirm again whether to\nreboot the device',
      confirmText: 'Confirm',
    );
    if (!ok || !mounted) return;
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_REBOOT, {'reset': 0}),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Modify network settings',
      body: ListView(
        children: [
          _SettingsNavRow(
            title: 'Network settings',
            onTap: () => _open(
              device.isV2
                  ? ModifyNetworkV2Page(device: device)
                  : ModifyNetworkV1Page(device: device),
            ),
          ),
          const _SettingsDivider(),
          _SettingsNavRow(
            title: 'MQTT settings',
            onTap: () => _open(ModifyMqttPage(device: device)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(53, 100, 53, 20),
            child: BlueValueButton(text: 'Connect', onTap: _connect),
          ),
        ],
      ),
    );
  }
}
