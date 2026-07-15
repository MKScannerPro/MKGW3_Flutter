import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/provision_common.dart';
import 'detail_mqtt_common.dart';

enum SimpleFilterFieldType { text, toggle, picker }

class SimpleFilterField {
  const SimpleFilterField({
    required this.key,
    required this.label,
    this.type = SimpleFilterFieldType.text,
    this.keyboardType,
    this.pickerOptions,
    this.maxLength,
    this.hint,
  });

  final String key;
  final String label;
  final SimpleFilterFieldType type;
  final TextInputType? keyboardType;
  final List<String>? pickerOptions;
  final int? maxLength;
  final String? hint;
}

typedef FilterPayloadBuilder = Map<String, dynamic>? Function(
  Map<String, TextEditingController> textCtrls,
  Map<String, bool> switchValues,
  Map<String, int> pickerValues,
  bool enableSwitch,
);

class SimpleMqttFilterPage extends StatefulWidget {
  const SimpleMqttFilterPage({
    super.key,
    required this.device,
    required this.title,
    required this.readMsgId,
    required this.configMsgId,
    required this.fields,
    this.enableLabel = 'Enable',
    this.showEnableSwitch = true,
    this.buildPayload,
  });

  final GatewayDevice device;
  final String title;
  final int readMsgId;
  final int configMsgId;
  final List<SimpleFilterField> fields;
  final String enableLabel;
  final bool showEnableSwitch;
  final FilterPayloadBuilder? buildPayload;

  @override
  State<SimpleMqttFilterPage> createState() => _SimpleMqttFilterPageState();
}

class _SimpleMqttFilterPageState extends State<SimpleMqttFilterPage>
    with MqttDetailPageMixin<SimpleMqttFilterPage> {
  @override
  GatewayDevice get device => widget.device;

  static const _switchKey = 'switch_value';

  final Map<String, TextEditingController> _textCtrls = {};
  final Map<String, bool> _switchValues = {};
  final Map<String, int> _pickerValues = {};
  bool _enableSwitch = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    for (final field in widget.fields) {
      switch (field.type) {
        case SimpleFilterFieldType.toggle:
          _switchValues[field.key] = false;
        case SimpleFilterFieldType.picker:
          _pickerValues[field.key] = 0;
        case SimpleFilterFieldType.text:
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
        _enableSwitch = readInt(data?[_switchKey]) == 1;
        for (final field in widget.fields) {
          switch (field.type) {
            case SimpleFilterFieldType.toggle:
              _switchValues[field.key] = readInt(data?[field.key]) == 1;
            case SimpleFilterFieldType.picker:
              final max = (field.pickerOptions?.length ?? 1) - 1;
              _pickerValues[field.key] =
                  readInt(data?[field.key]).clamp(0, max);
            case SimpleFilterFieldType.text:
              if (field.keyboardType == TextInputType.number) {
                final intVal = readInt(data?[field.key]);
                _textCtrls[field.key]?.text =
                    intVal == 0 ? '' : intVal.toString();
              } else {
                _textCtrls[field.key]?.text = readString(data?[field.key]);
              }
          }
        }
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Map<String, dynamic>? _defaultPayload() {
    final payload = <String, dynamic>{};
    if (widget.showEnableSwitch) {
      payload[_switchKey] = _enableSwitch ? 1 : 0;
    }
    for (final field in widget.fields) {
      switch (field.type) {
        case SimpleFilterFieldType.toggle:
          payload[field.key] = (_switchValues[field.key] ?? false) ? 1 : 0;
        case SimpleFilterFieldType.picker:
          payload[field.key] = _pickerValues[field.key] ?? 0;
        case SimpleFilterFieldType.text:
          final text = _textCtrls[field.key]?.text.trim() ?? '';
          if (field.keyboardType == TextInputType.number) {
            payload[field.key] = int.tryParse(text) ?? 0;
          } else {
            payload[field.key] = text;
          }
      }
    }
    return payload;
  }

  Future<void> _save() async {
    final payload = widget.buildPayload?.call(
          _textCtrls,
          _switchValues,
          _pickerValues,
          _enableSwitch,
        ) ??
        _defaultPayload();
    if (payload == null) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    await saveWithFeedback(
      () => api.config(device, widget.configMsgId, payload),
    );
  }

  Future<void> _pick(SimpleFilterField field) async {
    final options = field.pickerOptions ?? const [];
    if (options.isEmpty) {
      return;
    }
    final picked = await showBottomPicker(
      context: context,
      options: options,
      selectedIndex: _pickerValues[field.key] ?? 0,
    );
    if (picked != null) {
      setState(() => _pickerValues[field.key] = picked);
    }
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
                if (widget.showEnableSwitch)
                  SettingsCard(
                    child: SettingsSwitchRow(
                      label: widget.enableLabel,
                      value: _enableSwitch,
                      onChanged: (v) => setState(() => _enableSwitch = v),
                    ),
                  ),
                SettingsCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < widget.fields.length; i++) ...[
                        if (i > 0) const SettingsDivider(),
                        _buildField(widget.fields[i]),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildField(SimpleFilterField field) {
    switch (field.type) {
      case SimpleFilterFieldType.toggle:
        return SettingsSwitchRow(
          label: field.label,
          value: _switchValues[field.key] ?? false,
          onChanged: (v) => setState(() => _switchValues[field.key] = v),
        );
      case SimpleFilterFieldType.picker:
        final options = field.pickerOptions ?? const [];
        final index = (_pickerValues[field.key] ?? 0).clamp(
          0,
          options.isEmpty ? 0 : options.length - 1,
        );
        return SettingsNavRow(
          title: field.label,
          trailing: options.isEmpty ? '' : options[index],
          onTap: () => _pick(field),
        );
      case SimpleFilterFieldType.text:
        return SettingsWideTextField(
          controller: _textCtrls[field.key]!,
          label: field.label,
          hint: field.hint,
          keyboardType: field.keyboardType,
          maxLength: field.maxLength,
        );
    }
  }
}

Map<String, dynamic>? buildIBeaconPayload(
  Map<String, TextEditingController> textCtrls,
  Map<String, bool> switchValues,
  Map<String, int> pickerValues,
  bool enableSwitch,
) {
  final uuid = textCtrls['uuid']?.text.trim() ?? '';
  if (uuid.isNotEmpty && uuid.length % 2 != 0) {
    return null;
  }

  final majorMinStr = textCtrls['min_major']?.text.trim() ?? '';
  final majorMaxStr = textCtrls['max_major']?.text.trim() ?? '';
  final minorMinStr = textCtrls['min_minor']?.text.trim() ?? '';
  final minorMaxStr = textCtrls['max_minor']?.text.trim() ?? '';

  int parseRange(String text, int defaultValue) {
    if (text.isEmpty) {
      return defaultValue;
    }
    return int.tryParse(text) ?? defaultValue;
  }

  if ((majorMinStr.isNotEmpty) != (majorMaxStr.isNotEmpty)) {
    return null;
  }
  if ((minorMinStr.isNotEmpty) != (minorMaxStr.isNotEmpty)) {
    return null;
  }

  final majorMin = parseRange(majorMinStr, 0);
  final majorMax = parseRange(majorMaxStr, 65535);
  final minorMin = parseRange(minorMinStr, 0);
  final minorMax = parseRange(minorMaxStr, 65535);

  if (majorMin > 65535 || majorMax > 65535 || majorMax < majorMin) {
    return null;
  }
  if (minorMin > 65535 || minorMax > 65535 || minorMax < minorMin) {
    return null;
  }

  return {
    'switch_value': enableSwitch ? 1 : 0,
    'uuid': uuid,
    'min_major': majorMin,
    'max_major': majorMax,
    'min_minor': minorMin,
    'max_minor': minorMax,
  };
}

Map<String, dynamic>? buildUidPayload(
  Map<String, TextEditingController> textCtrls,
  Map<String, bool> switchValues,
  Map<String, int> pickerValues,
  bool enableSwitch,
) {
  final namespace = textCtrls['namespace']?.text.trim() ?? '';
  final instance = textCtrls['instance']?.text.trim() ?? '';
  if (namespace.isNotEmpty && namespace.length % 2 != 0) {
    return null;
  }
  if (instance.isNotEmpty && instance.length % 2 != 0) {
    return null;
  }
  return {
    'switch_value': enableSwitch ? 1 : 0,
    'namespace': namespace,
    'instance': instance,
  };
}

Map<String, dynamic>? buildUrlPayload(
  Map<String, TextEditingController> textCtrls,
  Map<String, bool> switchValues,
  Map<String, int> pickerValues,
  bool enableSwitch,
) {
  final url = textCtrls['url']?.text.trim() ?? '';
  if (url.length > 37) {
    return null;
  }
  return {
    'switch_value': enableSwitch ? 1 : 0,
    'url': url,
  };
}

Map<String, dynamic>? buildPirPayload(
  Map<String, TextEditingController> textCtrls,
  Map<String, bool> switchValues,
  Map<String, int> pickerValues,
  bool enableSwitch,
) {
  final majorMinStr = textCtrls['min_major']?.text.trim() ?? '';
  final majorMaxStr = textCtrls['max_major']?.text.trim() ?? '';
  final minorMinStr = textCtrls['min_minor']?.text.trim() ?? '';
  final minorMaxStr = textCtrls['max_minor']?.text.trim() ?? '';

  int parseRange(String text, int defaultValue) {
    if (text.isEmpty) {
      return defaultValue;
    }
    return int.tryParse(text) ?? defaultValue;
  }

  if ((majorMinStr.isNotEmpty) != (majorMaxStr.isNotEmpty)) {
    return null;
  }
  if ((minorMinStr.isNotEmpty) != (minorMaxStr.isNotEmpty)) {
    return null;
  }

  final majorMin = parseRange(majorMinStr, 0);
  final majorMax = parseRange(majorMaxStr, 65535);
  final minorMin = parseRange(minorMinStr, 0);
  final minorMax = parseRange(minorMaxStr, 65535);

  if (majorMin > 65535 || majorMax > 65535 || majorMax < majorMin) {
    return null;
  }
  if (minorMin > 65535 || minorMax > 65535 || minorMax < minorMin) {
    return null;
  }

  return {
    'switch_value': enableSwitch ? 1 : 0,
    'delay_response_status': pickerValues['delay_response_status'] ?? 0,
    'door_status': pickerValues['door_status'] ?? 0,
    'sensor_sensitivity': pickerValues['sensor_sensitivity'] ?? 0,
    'sensor_detection_status': pickerValues['sensor_detection_status'] ?? 0,
    'min_major': majorMin,
    'max_major': majorMax,
    'min_minor': minorMin,
    'max_minor': minorMax,
  };
}

class FilterIBeaconPage extends StatelessWidget {
  const FilterIBeaconPage({super.key, required this.device});
  final GatewayDevice device;

  @override
  Widget build(BuildContext context) {
    return SimpleMqttFilterPage(
      device: device,
      title: 'iBeacon',
      enableLabel: 'iBeacon',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_IBEACON,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_IBEACON,
      buildPayload: buildIBeaconPayload,
      fields: const [
        SimpleFilterField(key: 'uuid', label: 'iBeacon UUID', hint: 'Hex'),
        SimpleFilterField(
          key: 'min_major',
          label: 'iBeacon Major Min',
          keyboardType: TextInputType.number,
        ),
        SimpleFilterField(
          key: 'max_major',
          label: 'iBeacon Major Max',
          keyboardType: TextInputType.number,
        ),
        SimpleFilterField(
          key: 'min_minor',
          label: 'iBeacon Minor Min',
          keyboardType: TextInputType.number,
        ),
        SimpleFilterField(
          key: 'max_minor',
          label: 'iBeacon Minor Max',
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
      title: 'Eddystone-UID',
      enableLabel: 'Eddystone-UID',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_UID,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_UID,
      buildPayload: buildUidPayload,
      fields: const [
        SimpleFilterField(
          key: 'namespace',
          label: 'Namespace ID',
          hint: 'Hex',
          maxLength: 20,
        ),
        SimpleFilterField(
          key: 'instance',
          label: 'Instance ID',
          hint: 'Hex',
          maxLength: 12,
        ),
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
      title: 'Eddystone-URL',
      enableLabel: 'Eddystone-URL',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_URL,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_URL,
      buildPayload: buildUrlPayload,
      fields: const [
        SimpleFilterField(
          key: 'url',
          label: 'URL',
          maxLength: 37,
        ),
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
      title: 'Eddystone-TLM',
      enableLabel: 'Eddystone-TLM',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_TLM,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_TLM,
      fields: const [
        SimpleFilterField(
          key: 'tlm_version',
          label: 'TLM Version',
          type: SimpleFilterFieldType.picker,
          pickerOptions: tlmVersionOptions,
        ),
      ],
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
      title: 'BXP-Button',
      enableLabel: 'BXP- button',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_BXP_BUTTON,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_BXP_BUTTON,
      fields: const [
        SimpleFilterField(
          key: 'single_press',
          label: 'Single press mode',
          type: SimpleFilterFieldType.toggle,
        ),
        SimpleFilterField(
          key: 'double_press',
          label: 'Double press mode',
          type: SimpleFilterFieldType.toggle,
        ),
        SimpleFilterField(
          key: 'long_press',
          label: 'Long press mode',
          type: SimpleFilterFieldType.toggle,
        ),
        SimpleFilterField(
          key: 'abnormal_inactivity',
          label: 'Abnormal inactivity mode',
          type: SimpleFilterFieldType.toggle,
        ),
      ],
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
      title: 'PIR Presence',
      enableLabel: 'PIR Presence',
      readMsgId: MqttMsgId.READ_MSG_ID_FILTER_PIR,
      configMsgId: MqttMsgId.CONFIG_MSG_ID_FILTER_PIR,
      buildPayload: buildPirPayload,
      fields: const [
        SimpleFilterField(
          key: 'delay_response_status',
          label: 'Delay response status',
          type: SimpleFilterFieldType.picker,
          pickerOptions: pirDelayResponseOptions,
        ),
        SimpleFilterField(
          key: 'door_status',
          label: 'Door open/close status',
          type: SimpleFilterFieldType.picker,
          pickerOptions: pirDoorStatusOptions,
        ),
        SimpleFilterField(
          key: 'sensor_sensitivity',
          label: 'Sensor sensitivity',
          type: SimpleFilterFieldType.picker,
          pickerOptions: pirSensorSensitivityOptions,
        ),
        SimpleFilterField(
          key: 'sensor_detection_status',
          label: 'Detection status',
          type: SimpleFilterFieldType.picker,
          pickerOptions: pirDetectionStatusOptions,
        ),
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
