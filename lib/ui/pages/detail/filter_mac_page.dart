import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_device_api.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/provision_common.dart';
import 'detail_mqtt_common.dart';

class FilterMacPage extends StatefulWidget {
  const FilterMacPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<FilterMacPage> createState() => _FilterMacPageState();
}

class _FilterMacPageState extends State<FilterMacPage>
    with MqttDetailPageMixin<FilterMacPage> {
  @override
  GatewayDevice get device => widget.device;

  bool _precise = false;
  bool _reverse = false;
  final List<TextEditingController> _macCtrls = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final ctrl in _macCtrls) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _setMacs(List<String> macs) {
    for (final ctrl in _macCtrls) {
      ctrl.dispose();
    }
    _macCtrls
      ..clear()
      ..addAll(macs.map((mac) => TextEditingController(text: mac)));
    if (_macCtrls.isEmpty) {
      _macCtrls.add(TextEditingController());
    }
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(
        device,
        MqttMsgId.READ_MSG_ID_FILTER_MAC_ADDRESS,
      );
      if (!mounted) return;
      setState(() {
        _precise = readInt(data?['precise']) == 1;
        _reverse = readInt(data?['reverse']) == 1;
        _setMacs(readStringList(data?['mac']));
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    final macs = _macCtrls
        .map((c) => formatMac(c.text.trim()))
        .where((mac) => mac.isNotEmpty)
        .toList();
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_FILTER_MAC_ADDRESS, {
        'precise': _precise ? 1 : 0,
        'reverse': _reverse ? 1 : 0,
        'mac': macs,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'MAC Filter',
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
                ...List.generate(_macCtrls.length, (index) {
                  return SettingsCard(
                    child: SettingsWideTextField(
                      controller: _macCtrls[index],
                      label: 'MAC ${index + 1}',
                      hint: 'AA:BB:CC:DD:EE:FF',
                    ),
                  );
                }),
                SettingsCard(
                  child: BlueValueButton(
                    text: 'Add MAC',
                    onTap: () => setState(
                      () => _macCtrls.add(TextEditingController()),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class FilterAdvNamePage extends StatefulWidget {
  const FilterAdvNamePage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<FilterAdvNamePage> createState() => _FilterAdvNamePageState();
}

class _FilterAdvNamePageState extends State<FilterAdvNamePage>
    with MqttDetailPageMixin<FilterAdvNamePage> {
  @override
  GatewayDevice get device => widget.device;

  bool _precise = false;
  bool _reverse = false;
  final List<TextEditingController> _nameCtrls = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final ctrl in _nameCtrls) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _setNames(List<String> names) {
    for (final ctrl in _nameCtrls) {
      ctrl.dispose();
    }
    _nameCtrls
      ..clear()
      ..addAll(names.map((name) => TextEditingController(text: name)));
    if (_nameCtrls.isEmpty) {
      _nameCtrls.add(TextEditingController());
    }
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(
        device,
        MqttMsgId.READ_MSG_ID_FILTER_ADV_NAME,
      );
      if (!mounted) return;
      setState(() {
        _precise = readInt(data?['precise']) == 1;
        _reverse = readInt(data?['reverse']) == 1;
        _setNames(readStringList(data?['name']));
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    final names = _nameCtrls
        .map((c) => c.text.trim())
        .where((name) => name.isNotEmpty)
        .toList();
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_FILTER_ADV_NAME, {
        'precise': _precise ? 1 : 0,
        'reverse': _reverse ? 1 : 0,
        'name': names,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'ADV Name Filter',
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
                ...List.generate(_nameCtrls.length, (index) {
                  return SettingsCard(
                    child: SettingsWideTextField(
                      controller: _nameCtrls[index],
                      label: 'ADV Name ${index + 1}',
                    ),
                  );
                }),
                SettingsCard(
                  child: BlueValueButton(
                    text: 'Add Name',
                    onTap: () => setState(
                      () => _nameCtrls.add(TextEditingController()),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class FilterRelationshipPage extends StatefulWidget {
  const FilterRelationshipPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<FilterRelationshipPage> createState() => _FilterRelationshipPageState();
}

class _FilterRelationshipPageState extends State<FilterRelationshipPage>
    with MqttDetailPageMixin<FilterRelationshipPage> {
  @override
  GatewayDevice get device => widget.device;

  int _selected = 0;
  bool _loading = true;

  List<String> get _options => device.isV2
      ? relationshipOptions
      : relationshipOptions.take(8).toList();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(
        device,
        MqttMsgId.READ_MSG_ID_FILTER_RELATIONSHIP,
      );
      if (!mounted) return;
      setState(() {
        _selected = readInt(data?['relation']).clamp(0, _options.length - 1);
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_FILTER_RELATIONSHIP, {
        'relation': _selected,
      }),
    );
  }

  Future<void> _pick() async {
    final picked = await showBottomPicker(
      context: context,
      options: _options,
      selectedIndex: _selected,
    );
    if (picked != null) {
      setState(() => _selected = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Filter Relationship',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsNavRow(
                    title: 'Relationship',
                    trailing: _options[_selected],
                    onTap: _pick,
                  ),
                ),
              ],
            ),
    );
  }
}

class FilterPhyPage extends StatefulWidget {
  const FilterPhyPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<FilterPhyPage> createState() => _FilterPhyPageState();
}

class _FilterPhyPageState extends State<FilterPhyPage>
    with MqttDetailPageMixin<FilterPhyPage> {
  @override
  GatewayDevice get device => widget.device;

  int _selected = 0;
  bool _loading = true;

  List<String> get _options =>
      device.isV2 ? phyOptionsV2 : phyOptionsV1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_FILTER_PHY);
      if (!mounted) return;
      setState(() {
        _selected =
            readInt(data?['phy_filter']).clamp(0, _options.length - 1);
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_FILTER_PHY, {
        'phy_filter': _selected,
      }),
    );
  }

  Future<void> _pick() async {
    final picked = await showBottomPicker(
      context: context,
      options: _options,
      selectedIndex: _selected,
    );
    if (picked != null) {
      setState(() => _selected = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'PHY Filter',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsNavRow(
                    title: 'PHY',
                    trailing: _options[_selected],
                    onTap: _pick,
                  ),
                ),
              ],
            ),
    );
  }
}

class FilterDuplicatePage extends StatefulWidget {
  const FilterDuplicatePage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<FilterDuplicatePage> createState() => _FilterDuplicatePageState();
}

class _FilterDuplicatePageState extends State<FilterDuplicatePage>
    with MqttDetailPageMixin<FilterDuplicatePage> {
  @override
  GatewayDevice get device => widget.device;

  int _rule = 0;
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
        MqttMsgId.READ_MSG_ID_DUPLICATE_DATA_FILTER,
      );
      if (!mounted) return;
      setState(() {
        _rule = readInt(data?['rule']).clamp(0, duplicateFilterOptions.length - 1);
        _timeoutCtrl.text = readInt(data?['timeout']).toString();
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    await saveWithFeedback(
      () => api.config(
        device,
        MqttMsgId.CONFIG_MSG_ID_DUPLICATE_DATA_FILTER,
        {
          'rule': _rule,
          'timeout': int.tryParse(_timeoutCtrl.text.trim()) ?? 0,
        },
      ),
    );
  }

  Future<void> _pickRule() async {
    final picked = await showBottomPicker(
      context: context,
      options: duplicateFilterOptions,
      selectedIndex: _rule,
    );
    if (picked != null) {
      setState(() => _rule = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Duplicate Filter',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsNavRow(
                    title: 'Filter By',
                    trailing: duplicateFilterOptions[_rule],
                    onTap: _pickRule,
                  ),
                ),
                if (_rule > 0)
                  SettingsCard(
                    child: SettingsWideTextField(
                      controller: _timeoutCtrl,
                      label: 'Filtering Period (s)',
                      keyboardType: TextInputType.number,
                    ),
                  ),
              ],
            ),
    );
  }
}
