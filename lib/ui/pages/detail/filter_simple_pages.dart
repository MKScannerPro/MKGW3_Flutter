import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/provision_common.dart';
import 'detail_mqtt_common.dart';

class SimpleFilterField {
  const SimpleFilterField({
    required this.key,
    required this.label,
    this.isSwitch = false,
    this.keyboardType,
  });

  final String key;
  final String label;
  final bool isSwitch;
  final TextInputType? keyboardType;
}

class SimpleMqttFilterPage extends StatefulWidget {
  const SimpleMqttFilterPage({
    super.key,
    required this.device,
    required this.title,
    required this.readMsgId,
    required this.configMsgId,
    required this.fields,
    this.switchKey = 'switch_value',
  });

  final GatewayDevice device;
  final String title;
  final int readMsgId;
  final int configMsgId;
  final List<SimpleFilterField> fields;
  final String switchKey;

  @override
  State<SimpleMqttFilterPage> createState() => _SimpleMqttFilterPageState();
}

class _SimpleMqttFilterPageState extends State<SimpleMqttFilterPage>
    with MqttDetailPageMixin<SimpleMqttFilterPage> {
  @override
  GatewayDevice get device => widget.device;

  final Map<String, TextEditingController> _textCtrls = {};
  final Map<String, bool> _switchValues = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    for (final field in widget.fields) {
      if (field.isSwitch) {
        _switchValues[field.key] = false;
      } else {
        _textCtrls[field.key] = TextEditingController();
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final ctrl in _textCtrls.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, widget.readMsgId);
      if (!mounted) return;
      setState(() {
        for (final field in widget.fields) {
          if (field.isSwitch) {
            _switchValues[field.key] = readInt(data?[field.key]) == 1;
          } else {
            _textCtrls[field.key]?.text = readString(data?[field.key]);
          }
        }
        if (data != null && data.containsKey(widget.switchKey)) {
          _switchValues[widget.switchKey] =
              readInt(data[widget.switchKey]) == 1;
        }
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    final payload = <String, dynamic>{};
    for (final field in widget.fields) {
      if (field.isSwitch) {
        payload[field.key] = (_switchValues[field.key] ?? false) ? 1 : 0;
      } else {
        final text = _textCtrls[field.key]?.text.trim() ?? '';
        if (field.keyboardType == TextInputType.number) {
          payload[field.key] = int.tryParse(text) ?? 0;
        } else {
          payload[field.key] = text;
        }
      }
    }
    if (_switchValues.containsKey(widget.switchKey)) {
      payload[widget.switchKey] =
          (_switchValues[widget.switchKey] ?? false) ? 1 : 0;
    }
    await saveWithFeedback(
      () => api.config(device, widget.configMsgId, payload),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: widget.title,
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                if (_switchValues.containsKey(widget.switchKey))
                  SettingsCard(
                    child: SettingsSwitchRow(
                      label: 'Enable',
                      value: _switchValues[widget.switchKey] ?? false,
                      onChanged: (v) => setState(
                        () => _switchValues[widget.switchKey] = v,
                      ),
                    ),
                  ),
                SettingsCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < widget.fields.length; i++) ...[
                        if (i > 0) const SettingsDivider(),
                        if (widget.fields[i].isSwitch)
                          SettingsSwitchRow(
                            label: widget.fields[i].label,
                            value: _switchValues[widget.fields[i].key] ?? false,
                            onChanged: (v) => setState(
                              () => _switchValues[widget.fields[i].key] = v,
                            ),
                          )
                        else
                          SettingsWideTextField(
                            controller: _textCtrls[widget.fields[i].key]!,
                            label: widget.fields[i].label,
                            keyboardType: widget.fields[i].keyboardType,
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

class FilterIBeaconPage extends StatelessWidget {
  const FilterIBeaconPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  Widget build(BuildContext context) {
    return SimpleMqttFilterPage(
      device: device,
      title: 'iBeacon Filter',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_IBEACON,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_IBEACON,
      fields: const [
        SimpleFilterField(key: 'uuid', label: 'UUID'),
        SimpleFilterField(
          key: 'min_major',
          label: 'Major Min',
          keyboardType: TextInputType.number,
        ),
        SimpleFilterField(
          key: 'max_major',
          label: 'Major Max',
          keyboardType: TextInputType.number,
        ),
        SimpleFilterField(
          key: 'min_minor',
          label: 'Minor Min',
          keyboardType: TextInputType.number,
        ),
        SimpleFilterField(
          key: 'max_minor',
          label: 'Minor Max',
          keyboardType: TextInputType.number,
        ),
      ],
    );
  }
}

class FilterUidPage extends StatelessWidget {
  const FilterUidPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  Widget build(BuildContext context) {
    return SimpleMqttFilterPage(
      device: device,
      title: 'UID Filter',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_UID,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_UID,
      fields: const [
        SimpleFilterField(key: 'namespace', label: 'Namespace'),
        SimpleFilterField(key: 'instance', label: 'Instance'),
      ],
    );
  }
}

class FilterUrlPage extends StatelessWidget {
  const FilterUrlPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  Widget build(BuildContext context) {
    return SimpleMqttFilterPage(
      device: device,
      title: 'URL Filter',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_URL,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_URL,
      fields: const [
        SimpleFilterField(key: 'url', label: 'URL'),
      ],
    );
  }
}

class FilterTlmPage extends StatelessWidget {
  const FilterTlmPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  Widget build(BuildContext context) {
    return SimpleMqttFilterPage(
      device: device,
      title: 'TLM Filter',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_TLM,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_TLM,
      fields: const [],
    );
  }
}

class FilterBxpPage extends StatelessWidget {
  const FilterBxpPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  Widget build(BuildContext context) {
    return SimpleMqttFilterPage(
      device: device,
      title: 'BXP Filter',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_BXP_BUTTON,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_BXP_BUTTON,
      fields: const [],
    );
  }
}

class FilterPirPage extends StatelessWidget {
  const FilterPirPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  Widget build(BuildContext context) {
    return SimpleMqttFilterPage(
      device: device,
      title: 'PIR Filter',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_PIR,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_PIR,
      fields: const [],
    );
  }
}

class FilterOtherPage extends StatelessWidget {
  const FilterOtherPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  Widget build(BuildContext context) {
    return SimpleMqttFilterPage(
      device: device,
      title: 'Other Filter',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_OTHER,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_OTHER,
      fields: const [
        SimpleFilterField(key: 'raw_data', label: 'Raw Data'),
      ],
    );
  }
}

class FilterTofPage extends StatelessWidget {
  const FilterTofPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  Widget build(BuildContext context) {
    return SimpleMqttFilterPage(
      device: device,
      title: 'TOF Filter',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_TOF,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_TOF,
      fields: const [],
    );
  }
}

class FilterNanoPage extends StatelessWidget {
  const FilterNanoPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  Widget build(BuildContext context) {
    return SimpleMqttFilterPage(
      device: device,
      title: 'Nano Filter',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_NANO,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_NANO,
      fields: const [],
    );
  }
}
