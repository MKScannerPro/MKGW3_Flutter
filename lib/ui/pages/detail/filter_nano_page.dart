import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/provision_common.dart';
import 'detail_mqtt_common.dart';
import 'filter_common_widgets.dart';

class FilterNanoPage extends StatefulWidget {
  const FilterNanoPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<FilterNanoPage> createState() => _FilterNanoPageState();
}

class _FilterNanoPageState extends State<FilterNanoPage>
    with MqttDetailPageMixin<FilterNanoPage> {
  @override
  GatewayDevice get device => widget.device;

  bool _enable = false;
  int _triggerType = 0;
  final List<TextEditingController> _idCtrls = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    disposeControllers(_idCtrls);
    super.dispose();
  }

  void _setIds(List<String> ids) {
    disposeControllers(_idCtrls);
    _idCtrls
      ..clear()
      ..addAll(buildControllersFromValues(ids));
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_FILTER_NANO);
      if (!mounted) return;
      setState(() {
        _enable = readInt(data?['switch_value']) == 1;
        _triggerType =
            readInt(data?['adv_type']).clamp(0, nanoTriggerTypeOptions.length - 1);
        _setIds(readStringList(data?['mf_id']));
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _pickTriggerType() async {
    final picked = await showBottomPicker(
      context: context,
      options: nanoTriggerTypeOptions,
      selectedIndex: _triggerType,
    );
    if (picked != null) {
      setState(() => _triggerType = picked);
    }
  }

  void _addId() {
    if (_idCtrls.length >= 10) {
      showDetailSnack(context, 'You can set up to 10 filters!');
      return;
    }
    setState(() => _idCtrls.add(TextEditingController()));
  }

  Future<void> _deleteId() async {
    if (_idCtrls.isEmpty) {
      showDetailSnack(context, 'There are currently no filters to delete');
      return;
    }
    final confirmed = await confirmDeleteLastFilter(context);
    if (!confirmed || !mounted) {
      return;
    }
    setState(() {
      _idCtrls.removeLast().dispose();
    });
  }

  bool _validateIds(List<String> ids) {
    for (final id in ids) {
      if (id.length != 4) {
        return false;
      }
    }
    return true;
  }

  Future<void> _save() async {
    final ids = _idCtrls.map((c) => c.text.trim()).toList();
    if (!_validateIds(ids)) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_FILTER_NANO, {
        'switch_value': _enable ? 1 : 0,
        'adv_type': _triggerType,
        'mf_id': ids,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'NanoBeacon info',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsSwitchRow(
                    label: 'NanoBeacon info',
                    value: _enable,
                    onChanged: (v) => setState(() => _enable = v),
                  ),
                ),
                SettingsCard(
                  child: SettingsNavRow(
                    title: 'Trigger type',
                    trailing: nanoTriggerTypeOptions[_triggerType],
                    onTap: _pickTriggerType,
                  ),
                ),
                ...List.generate(_idCtrls.length, (index) {
                  return SettingsCard(
                    child: SettingsWideTextField(
                      controller: _idCtrls[index],
                      label: 'ID ${index + 1}',
                      hint: '4 hex chars',
                      maxLength: 4,
                    ),
                  );
                }),
                FilterAddDeleteBar(onAdd: _addId, onDelete: _deleteId),
              ],
            ),
    );
  }
}
