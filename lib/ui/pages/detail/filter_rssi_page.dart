import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import 'detail_mqtt_common.dart';

class FilterRssiPage extends StatefulWidget {
  const FilterRssiPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<FilterRssiPage> createState() => _FilterRssiPageState();
}

class _FilterRssiPageState extends State<FilterRssiPage>
    with MqttDetailPageMixin<FilterRssiPage> {
  @override
  GatewayDevice get device => widget.device;

  double _rssi = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_FILTER_RSSI);
      if (!mounted) return;
      final rssi = readInt(data?['rssi'], defaultValue: -127);
      setState(() {
        _rssi = (rssi + 127).toDouble().clamp(0, 127);
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    final rssi = _rssi.round() - 127;
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_FILTER_RSSI, {
        'rssi': rssi,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'RSSI Filter',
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
              ],
            ),
    );
  }
}
