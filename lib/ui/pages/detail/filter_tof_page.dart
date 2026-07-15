import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/provision_common.dart';
import 'detail_mqtt_common.dart';
import 'filter_common_widgets.dart';

class FilterTofPage extends StatefulWidget {
  const FilterTofPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<FilterTofPage> createState() => _FilterTofPageState();
}

class _FilterTofPageState extends State<FilterTofPage>
    with MqttDetailPageMixin<FilterTofPage> {
  @override
  GatewayDevice get device => widget.device;

  bool _enable = false;
  final List<TextEditingController> _codeCtrls = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    disposeControllers(_codeCtrls);
    super.dispose();
  }

  void _setCodes(List<String> codes) {
    disposeControllers(_codeCtrls);
    _codeCtrls
      ..clear()
      ..addAll(buildControllersFromValues(codes));
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_FILTER_TOF);
      if (!mounted) return;
      setState(() {
        _enable = readInt(data?['switch_value']) == 1;
        _setCodes(readStringList(data?['mfg_code']));
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  void _addCode() {
    if (_codeCtrls.length >= 10) {
      showDetailSnack(context, 'You can set up to 10 filters!');
      return;
    }
    setState(() => _codeCtrls.add(TextEditingController()));
  }

  Future<void> _deleteCode() async {
    if (_codeCtrls.isEmpty) {
      showDetailSnack(context, 'There are currently no filters to delete');
      return;
    }
    final confirmed = await confirmDeleteLastFilter(context);
    if (!confirmed || !mounted) {
      return;
    }
    setState(() {
      _codeCtrls.removeLast().dispose();
    });
  }

  bool _validateCodes(List<String> codes) {
    for (final code in codes) {
      if (code.length != 4) {
        return false;
      }
    }
    return true;
  }

  Future<void> _save() async {
    final codes = _codeCtrls.map((c) => c.text.trim()).toList();
    if (!_validateCodes(codes)) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_FILTER_TOF, {
        'switch_value': _enable ? 1 : 0,
        'mfg_code': codes,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'MK TOF',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsSwitchRow(
                    label: 'MK TOF',
                    value: _enable,
                    onChanged: (v) => setState(() => _enable = v),
                  ),
                ),
                ...List.generate(_codeCtrls.length, (index) {
                  return SettingsCard(
                    child: SettingsWideTextField(
                      controller: _codeCtrls[index],
                      label: 'Code ${index + 1}',
                      hint: '4 hex chars',
                      maxLength: 4,
                    ),
                  );
                }),
                FilterAddDeleteBar(onAdd: _addCode, onDelete: _deleteCode),
              ],
            ),
    );
  }
}
