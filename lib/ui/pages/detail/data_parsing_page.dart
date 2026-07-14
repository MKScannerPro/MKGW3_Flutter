import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import 'detail_mqtt_common.dart';

class DataParsingPage extends StatefulWidget {
  const DataParsingPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<DataParsingPage> createState() => _DataParsingPageState();
}

class _DataParsingPageState extends State<DataParsingPage>
    with MqttDetailPageMixin<DataParsingPage> {
  @override
  GatewayDevice get device => widget.device;

  final Map<String, bool> _switches = {
    'iBeacon_switch': false,
    'eddystone_uid_switch': false,
    'eddystone_tlm_switch': false,
    'eddystone_url_switch': false,
    'bxp_acc_switch': false,
    'bxp_th_switch': false,
    'bxp_devinfo_switch': false,
    'bxp_button_switch': false,
    'bxp_tag&sensor_switch': false,
    'mk_pir_switch': false,
    'mk_tof_switch': false,
    'nanobeacon_info_switch': false,
  };

  static const _labels = {
    'iBeacon_switch': 'iBeacon',
    'eddystone_uid_switch': 'Eddystone UID',
    'eddystone_tlm_switch': 'Eddystone TLM',
    'eddystone_url_switch': 'Eddystone URL',
    'bxp_acc_switch': 'BXP ACC',
    'bxp_th_switch': 'BXP TH',
    'bxp_devinfo_switch': 'BXP Device Info',
    'bxp_button_switch': 'BXP Button',
    'bxp_tag&sensor_switch': 'BXP Tag/Sensor',
    'mk_pir_switch': 'PIR',
    'mk_tof_switch': 'TOF',
    'nanobeacon_info_switch': 'NanoBeacon',
  };

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_DATA_PARSING);
      if (!mounted) return;
      setState(() {
        for (final key in _switches.keys) {
          _switches[key] = readInt(data?[key]) == 1;
        }
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    final payload = <String, dynamic>{};
    for (final entry in _switches.entries) {
      payload[entry.key] = entry.value ? 1 : 0;
    }
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_DATA_PARSING, payload),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Data Parsing',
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
                      for (var i = 0; i < _switches.length; i++) ...[
                        if (i > 0) const SettingsDivider(),
                        SettingsSwitchRow(
                          label: _labels[_switches.keys.elementAt(i)]!,
                          value: _switches.values.elementAt(i),
                          onChanged: (v) {
                            final key = _switches.keys.elementAt(i);
                            setState(() => _switches[key] = v);
                          },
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
