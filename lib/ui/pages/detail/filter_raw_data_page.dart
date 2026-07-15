import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../theme/device_detail_theme.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import 'detail_mqtt_common.dart';
import 'filter_bxp_tag_page.dart';
import 'filter_nano_page.dart';
import 'filter_other_page.dart';
import 'filter_simple_pages.dart';
import 'filter_tof_page.dart';

/// Beacon / raw-data filter hub — mirrors Android [FilterRawDataSwitchKgw3Activity].
class FilterRawDataPage extends StatefulWidget {
  const FilterRawDataPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<FilterRawDataPage> createState() => _FilterRawDataPageState();
}

class _FilterRawDataPageState extends State<FilterRawDataPage>
    with MqttDetailPageMixin<FilterRawDataPage> {
  @override
  GatewayDevice get device => widget.device;

  bool _loading = true;
  bool _bxpDeviceInfo = false;
  bool _bxpAcc = false;
  bool _bxpTh = false;

  final Map<String, bool> _switches = {
    'ibeacon': false,
    'eddystone_uid': false,
    'eddystone_url': false,
    'eddystone_tlm': false,
    'bxp_button': false,
    'bxp_tag': false,
    'pir': false,
    'other': false,
    'mk_tof': false,
    'nano_beacon_info': false,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(
        device,
        MqttMsgId.READ_MSG_ID_FILTER_RAW_DATA_SWITCH,
      );
      if (!mounted) return;
      setState(() {
        _switches['ibeacon'] = readInt(data?['ibeacon']) == 1;
        _switches['eddystone_uid'] = readInt(data?['eddystone_uid']) == 1;
        _switches['eddystone_url'] = readInt(data?['eddystone_url']) == 1;
        _switches['eddystone_tlm'] = readInt(data?['eddystone_tlm']) == 1;
        _bxpDeviceInfo = readInt(data?['bxp_devinfo']) == 1;
        _bxpAcc = readInt(data?['bxp_acc']) == 1;
        _bxpTh = readInt(data?['bxp_th']) == 1;
        _switches['bxp_button'] = readInt(data?['bxp_button']) == 1;
        _switches['bxp_tag'] = readInt(data?['bxp_tag']) == 1;
        _switches['pir'] = readInt(data?['pir']) == 1;
        _switches['other'] = readInt(data?['other']) == 1;
        if (device.isV2) {
          _switches['mk_tof'] = readInt(data?['mk_tof']) == 1;
          _switches['nano_beacon_info'] =
              readInt(data?['nano_beacon_info']) == 1;
        }
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _setBxpSwitch({
    required int configMsgId,
    required bool value,
    required void Function(bool) writeValue,
  }) async {
    writeValue(value);
    setState(() {});
    final ok = await saveWithFeedback(
      () => api.config(device, configMsgId, {'switch_value': value ? 1 : 0}),
      successMessage: 'Set up succeed',
      failureMessage: 'Set up failed',
    );
    if (!ok && mounted) {
      writeValue(!value);
      setState(() {});
    } else if (mounted) {
      await _load();
    }
  }

  Future<void> _openDetail(Widget page) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (mounted) {
      await _load();
    }
  }

  String _onOff(String key) => (_switches[key] ?? false) ? 'ON' : 'OFF';

  @override
  Widget build(BuildContext context) {
    final tagTitle =
        device.isV2 ? 'BXP - Tag/Sensor' : 'BXP - Tag';

    return DetailScaffold(
      title: 'Filter by Raw Data',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                _RawDataNavRow(
                  title: 'iBeacon',
                  trailing: _onOff('ibeacon'),
                  onTap: () => _openDetail(FilterIBeaconPage(device: device)),
                ),
                const _RawDataDivider(),
                _RawDataNavRow(
                  title: 'Eddystone-UID',
                  trailing: _onOff('eddystone_uid'),
                  onTap: () => _openDetail(FilterUidPage(device: device)),
                ),
                const _RawDataDivider(),
                _RawDataNavRow(
                  title: 'Eddystone-URL',
                  trailing: _onOff('eddystone_url'),
                  onTap: () => _openDetail(FilterUrlPage(device: device)),
                ),
                const _RawDataDivider(),
                _RawDataNavRow(
                  title: 'Eddystone-TLM',
                  trailing: _onOff('eddystone_tlm'),
                  onTap: () => _openDetail(FilterTlmPage(device: device)),
                ),
                const _RawDataDivider(),
                Material(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: SettingsSwitchRow(
                      label: 'BXP-Device info',
                      value: _bxpDeviceInfo,
                      onChanged: (v) => _setBxpSwitch(
                        configMsgId:
                            MqttMsgId.CONFIG_MSG_ID_FILTER_BXP_DEVICE_INFO,
                        value: v,
                        writeValue: (val) => _bxpDeviceInfo = val,
                      ),
                    ),
                  ),
                ),
                const _RawDataDivider(),
                Material(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: SettingsSwitchRow(
                      label: 'BXP – ACC',
                      value: _bxpAcc,
                      onChanged: (v) => _setBxpSwitch(
                        configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_BXP_ACC,
                        value: v,
                        writeValue: (val) => _bxpAcc = val,
                      ),
                    ),
                  ),
                ),
                const _RawDataDivider(),
                Material(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: SettingsSwitchRow(
                      label: 'BXP – T&H',
                      value: _bxpTh,
                      onChanged: (v) => _setBxpSwitch(
                        configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_BXP_TH,
                        value: v,
                        writeValue: (val) => _bxpTh = val,
                      ),
                    ),
                  ),
                ),
                const _RawDataDivider(),
                _RawDataNavRow(
                  title: 'BXP - Button',
                  trailing: _onOff('bxp_button'),
                  onTap: () => _openDetail(FilterBxpPage(device: device)),
                ),
                const _RawDataDivider(),
                _RawDataNavRow(
                  title: tagTitle,
                  trailing: _onOff('bxp_tag'),
                  onTap: () => _openDetail(FilterBxpTagPage(device: device)),
                ),
                const _RawDataDivider(),
                _RawDataNavRow(
                  title: 'PIR Presence',
                  trailing: _onOff('pir'),
                  onTap: () => _openDetail(FilterPirPage(device: device)),
                ),
                if (device.isV2) ...[
                  const _RawDataDivider(),
                  _RawDataNavRow(
                    title: 'MK TOF',
                    trailing: _onOff('mk_tof'),
                    onTap: () => _openDetail(FilterTofPage(device: device)),
                  ),
                  const _RawDataDivider(),
                  _RawDataNavRow(
                    title: 'NanoBeacon info',
                    trailing: _onOff('nano_beacon_info'),
                    onTap: () => _openDetail(FilterNanoPage(device: device)),
                  ),
                ],
                const _RawDataDivider(),
                _RawDataNavRow(
                  title: 'Other',
                  trailing: _onOff('other'),
                  onTap: () => _openDetail(FilterOtherPage(device: device)),
                ),
                const SizedBox(height: 20),
              ],
            ),
    );
  }
}

class _RawDataDivider extends StatelessWidget {
  const _RawDataDivider();

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: DeviceDetailTheme.divider);
  }
}

class _RawDataNavRow extends StatelessWidget {
  const _RawDataNavRow({
    required this.title,
    required this.trailing,
    required this.onTap,
  });

  final String title;
  final String trailing;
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
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    color: DeviceDetailTheme.textPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  trailing,
                  style: const TextStyle(
                    fontSize: 15,
                    color: DeviceDetailTheme.textPrimary,
                  ),
                ),
                const SizedBox(width: 6),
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
