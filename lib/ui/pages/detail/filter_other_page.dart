import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/provision_common.dart';
import 'detail_mqtt_common.dart';
import 'filter_common_widgets.dart';

class OtherFilterRule {
  OtherFilterRule({
    required this.typeCtrl,
    required this.startCtrl,
    required this.endCtrl,
    required this.rawDataCtrl,
  });

  final TextEditingController typeCtrl;
  final TextEditingController startCtrl;
  final TextEditingController endCtrl;
  final TextEditingController rawDataCtrl;

  void dispose() {
    typeCtrl.dispose();
    startCtrl.dispose();
    endCtrl.dispose();
    rawDataCtrl.dispose();
  }

  static OtherFilterRule fromJson(Map<String, dynamic> json) {
    final type = readString(json['type']);
    final start = readInt(json['start']);
    final end = readInt(json['end']);
    return OtherFilterRule(
      typeCtrl: TextEditingController(
        text: type.isEmpty || type == '00' ? '' : type,
      ),
      startCtrl: TextEditingController(text: start == 0 ? '' : start.toString()),
      endCtrl: TextEditingController(text: end == 0 ? '' : end.toString()),
      rawDataCtrl: TextEditingController(text: readString(json['raw_data'])),
    );
  }
}

class FilterOtherPage extends StatefulWidget {
  const FilterOtherPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<FilterOtherPage> createState() => _FilterOtherPageState();
}

class _FilterOtherPageState extends State<FilterOtherPage>
    with MqttDetailPageMixin<FilterOtherPage> {
  @override
  GatewayDevice get device => widget.device;

  bool _enable = false;
  int _relationIndex = 0;
  final List<OtherFilterRule> _rules = [];
  bool _loading = true;

  List<String> get _relationOptions => otherRelationOptions(_rules.length);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final rule in _rules) {
      rule.dispose();
    }
    super.dispose();
  }

  void _setRules(List<OtherFilterRule> rules) {
    for (final rule in _rules) {
      rule.dispose();
    }
    _rules
      ..clear()
      ..addAll(rules);
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_FILTER_OTHER);
      if (!mounted) return;
      setState(() {
        _enable = readInt(data?['switch_value']) == 1;
        final relation = readInt(data?['relation']);
        final ruleList = data?['rule'];
        final rules = <OtherFilterRule>[];
        if (ruleList is List) {
          for (final item in ruleList) {
            if (item is Map) {
              rules.add(
                OtherFilterRule.fromJson(Map<String, dynamic>.from(item)),
              );
            }
          }
        }
        _setRules(rules);
        _relationIndex = otherRelationToIndex(relation, rules.length);
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  void _addRule() {
    if (_rules.length >= 3) {
      showDetailSnack(context, 'You can set up to 3 filters!');
      return;
    }
    setState(() {
      _rules.add(
        OtherFilterRule(
          typeCtrl: TextEditingController(),
          startCtrl: TextEditingController(),
          endCtrl: TextEditingController(),
          rawDataCtrl: TextEditingController(),
        ),
      );
      _relationIndex = _relationOptions.length - 1;
    });
  }

  Future<void> _deleteRule() async {
    if (_rules.isEmpty) {
      showDetailSnack(context, 'There are currently no filters to delete');
      return;
    }
    final confirmed = await confirmDeleteLastFilter(context);
    if (!confirmed || !mounted) {
      return;
    }
    setState(() {
      _rules.removeLast().dispose();
      _relationIndex = _relationOptions.isEmpty
          ? 0
          : _relationIndex.clamp(0, _relationOptions.length - 1);
    });
  }

  Future<void> _pickRelation() async {
    final options = _relationOptions;
    if (options.isEmpty) {
      return;
    }
    final picked = await showBottomPicker(
      context: context,
      options: options,
      selectedIndex: _relationIndex.clamp(0, options.length - 1),
    );
    if (picked != null) {
      setState(() => _relationIndex = picked);
    }
  }

  Map<String, dynamic>? _buildRulePayload() {
    final rules = <Map<String, dynamic>>[];
    for (final rule in _rules) {
      final dataTypeStr = rule.typeCtrl.text.trim();
      final minStr = rule.startCtrl.text.trim();
      final maxStr = rule.endCtrl.text.trim();
      final rawDataStr = rule.rawDataCtrl.text.trim();

      var dataType = 0;
      if (dataTypeStr.isNotEmpty) {
        dataType = int.tryParse(dataTypeStr, radix: 16) ?? -1;
        if (dataType < 0 || dataType > 0xff) {
          return null;
        }
      }
      if (rawDataStr.isEmpty || rawDataStr.length % 2 != 0) {
        return null;
      }

      var min = 0;
      if (minStr.isNotEmpty) {
        min = int.tryParse(minStr) ?? -1;
        if (min < 1 || min > 29) {
          return null;
        }
      }
      var max = 0;
      if (maxStr.isNotEmpty) {
        max = int.tryParse(maxStr) ?? -1;
        if (max < 1 || max > 29) {
          return null;
        }
      }
      if (min == 0 && max != 0) {
        return null;
      }
      if (max < min) {
        return null;
      }
      if (min > 0) {
        final expectedLen = (max - min + 1) * 2;
        if (rawDataStr.length != expectedLen) {
          return null;
        }
      }

      rules.add({
        'type': dataType.toRadixString(16).padLeft(2, '0'),
        'start': min,
        'end': max,
        'raw_data': rawDataStr,
      });
    }

    return {
      'switch_value': _enable ? 1 : 0,
      'relation': otherRelationFromIndex(_rules.length, _relationIndex),
      'rule': rules,
    };
  }

  Future<void> _save() async {
    final payload = _buildRulePayload();
    if (payload == null) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    await saveWithFeedback(
      () => api.config(device, MqttMsgId.CONFIG_MSG_ID_FILTER_OTHER, payload),
    );
  }

  String _conditionLabel(int index) {
    switch (index) {
      case 0:
        return 'Condition A';
      case 1:
        return 'Condition B';
      default:
        return 'Condition C';
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Other',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsSwitchRow(
                    label: 'Other',
                    value: _enable,
                    onChanged: (v) => setState(() => _enable = v),
                  ),
                ),
                ...List.generate(_rules.length, (index) {
                  final rule = _rules[index];
                  return SettingsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _conditionLabel(index),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SettingsWideTextField(
                          controller: rule.typeCtrl,
                          label: 'Data Type',
                          hint: 'Hex',
                          maxLength: 2,
                        ),
                        const SizedBox(height: 8),
                        SettingsWideTextField(
                          controller: rule.startCtrl,
                          label: 'Byte Min',
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 8),
                        SettingsWideTextField(
                          controller: rule.endCtrl,
                          label: 'Byte Max',
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 8),
                        SettingsWideTextField(
                          controller: rule.rawDataCtrl,
                          label: 'Raw Data Field',
                          hint: 'Hex',
                          maxLength: 58,
                        ),
                      ],
                    ),
                  );
                }),
                FilterAddDeleteBar(onAdd: _addRule, onDelete: _deleteRule),
                if (_rules.isNotEmpty)
                  SettingsCard(
                    child: SettingsNavRow(
                      title: 'Filter Relationship',
                      trailing: _relationOptions[_relationIndex],
                      onTap: _pickRelation,
                    ),
                  ),
              ],
            ),
    );
  }
}
