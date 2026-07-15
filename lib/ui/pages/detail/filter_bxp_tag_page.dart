import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/provision_common.dart';
import 'detail_mqtt_common.dart';
import 'filter_common_widgets.dart';

class FilterBxpTagPage extends StatefulWidget {
  const FilterBxpTagPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<FilterBxpTagPage> createState() => _FilterBxpTagPageState();
}

class _FilterBxpTagPageState extends State<FilterBxpTagPage>
    with MqttDetailPageMixin<FilterBxpTagPage> {
  @override
  GatewayDevice get device => widget.device;

  bool _enable = false;
  bool _precise = false;
  bool _reverse = false;
  final List<TextEditingController> _tagCtrls = [];
  bool _loading = true;

  String get _title => device.isV2 ? 'BXP- Tag/Sensor' : 'BXP- Tag';
  String get _enableLabel => device.isV2 ? 'BXP- Tag/Sensor' : 'BXP- Tag';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    disposeControllers(_tagCtrls);
    super.dispose();
  }

  void _setTagIds(List<String> tagIds) {
    disposeControllers(_tagCtrls);
    _tagCtrls
      ..clear()
      ..addAll(buildControllersFromValues(tagIds));
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(
        device,
        MqttMsgId.READ_MSG_ID_FILTER_BXP_TAG,
      );
      if (!mounted) return;
      setState(() {
        _enable = readInt(data?['switch_value']) == 1;
        _precise = readInt(data?['precise']) == 1;
        _reverse = readInt(data?['reverse']) == 1;
        _setTagIds(readStringList(data?['tagid']));
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  void _addTag() {
    if (_tagCtrls.length >= 10) {
      showDetailSnack(context, 'You can set up to 10 filters!');
      return;
    }
    setState(() => _tagCtrls.add(TextEditingController()));
  }

  Future<void> _deleteTag() async {
    if (_tagCtrls.isEmpty) {
      showDetailSnack(context, 'There are currently no filters to delete');
      return;
    }
    final confirmed = await confirmDeleteLastFilter(context);
    if (!confirmed || !mounted) {
      return;
    }
    setState(() {
      _tagCtrls.removeLast().dispose();
    });
  }

  bool _validateTagIds(List<String> tagIds) {
    for (final tagId in tagIds) {
      if (tagId.isEmpty || tagId.length % 2 != 0) {
        return false;
      }
    }
    return true;
  }

  Future<void> _save() async {
    final tagIds = _tagCtrls.map((c) => c.text.trim()).toList();
    if (!_validateTagIds(tagIds)) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_FILTER_BXP_TAG, {
        'switch_value': _enable ? 1 : 0,
        'precise': _precise ? 1 : 0,
        'reverse': _reverse ? 1 : 0,
        'tagid': tagIds,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: _title,
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsSwitchRow(
                    label: _enableLabel,
                    value: _enable,
                    onChanged: (v) => setState(() => _enable = v),
                  ),
                ),
                SettingsCard(
                  child: Column(
                    children: [
                      SettingsSwitchRow(
                        label: 'Precise Match',
                        value: _precise,
                        onChanged: (v) => setState(() => _precise = v),
                      ),
                      const SettingsDivider(),
                      SettingsSwitchRow(
                        label: 'Reverse Filter',
                        value: _reverse,
                        onChanged: (v) => setState(() => _reverse = v),
                      ),
                    ],
                  ),
                ),
                ...List.generate(_tagCtrls.length, (index) {
                  return SettingsCard(
                    child: SettingsWideTextField(
                      controller: _tagCtrls[index],
                      label: 'ID ${index + 1}',
                      hint: 'Hex',
                    ),
                  );
                }),
                FilterAddDeleteBar(onAdd: _addTag, onDelete: _deleteTag),
              ],
            ),
    );
  }
}
