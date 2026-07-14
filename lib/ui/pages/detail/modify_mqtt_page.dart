import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/provision_common.dart';
import 'detail_mqtt_common.dart';

class ModifyMqttPage extends StatefulWidget {
  const ModifyMqttPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<ModifyMqttPage> createState() => _ModifyMqttPageState();
}

class _ModifyMqttPageState extends State<ModifyMqttPage>
    with MqttDetailPageMixin<ModifyMqttPage> {
  @override
  GatewayDevice get device => widget.device;

  final _hostCtrl = TextEditingController();
  final _portCtrl = TextEditingController();
  final _clientIdCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _subTopicCtrl = TextEditingController();
  final _pubTopicCtrl = TextEditingController();
  final _lwtTopicCtrl = TextEditingController();
  final _lwtPayloadCtrl = TextEditingController();
  final _keepAliveCtrl = TextEditingController(text: '60');

  int _connectMode = 0;
  int _qos = 0;
  int _lwtQos = 0;
  bool _cleanSession = true;
  bool _lwtEnable = false;
  bool _lwtRetain = false;
  bool _loading = true;

  static const _connectModeLabels = [
    'TCP',
    'TLS (no verify)',
    'TLS (CA)',
    'Mutual TLS',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final ctrl in [
      _hostCtrl,
      _portCtrl,
      _clientIdCtrl,
      _usernameCtrl,
      _passwordCtrl,
      _subTopicCtrl,
      _pubTopicCtrl,
      _lwtTopicCtrl,
      _lwtPayloadCtrl,
      _keepAliveCtrl,
    ]) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final data = await api.read(device, MqttMsgId.READ_MSG_ID_MQTT_SETTINGS);
      if (!mounted) return;
      setState(() {
        _connectMode = readInt(data?['security_type']);
        _hostCtrl.text = readString(data?['host']);
        _portCtrl.text = readInt(data?['port']).toString();
        _clientIdCtrl.text = readString(data?['client_id']);
        _usernameCtrl.text = readString(data?['username']);
        _passwordCtrl.text = readString(data?['passwd']);
        _subTopicCtrl.text = readString(data?['sub_topic']);
        _pubTopicCtrl.text = readString(data?['pub_topic']);
        _qos = readInt(data?['qos']);
        _cleanSession = readInt(data?['clean_session']) == 1;
        _keepAliveCtrl.text = readInt(data?['keepalive']).toString();
        _lwtEnable = readInt(data?['lwt_en']) == 1;
        _lwtQos = readInt(data?['lwt_qos']);
        _lwtRetain = readInt(data?['lwt_retain']) == 1;
        _lwtTopicCtrl.text = readString(data?['lwt_topic']);
        _lwtPayloadCtrl.text = readString(data?['lwt_payload']);
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Map<String, dynamic> _buildPayload() {
    return {
      'security_type': _connectMode,
      'host': _hostCtrl.text.trim(),
      'port': int.tryParse(_portCtrl.text.trim()) ?? 1883,
      'client_id': _clientIdCtrl.text.trim(),
      'username': _usernameCtrl.text.trim(),
      'passwd': _passwordCtrl.text,
      'sub_topic': _subTopicCtrl.text.trim(),
      'pub_topic': _pubTopicCtrl.text.trim(),
      'qos': _qos,
      'clean_session': _cleanSession ? 1 : 0,
      'keepalive': int.tryParse(_keepAliveCtrl.text.trim()) ?? 60,
      'lwt_en': _lwtEnable ? 1 : 0,
      'lwt_qos': _lwtQos,
      'lwt_retain': _lwtRetain ? 1 : 0,
      'lwt_topic': _lwtTopicCtrl.text.trim(),
      'lwt_payload': _lwtPayloadCtrl.text.trim(),
    };
  }

  Future<void> _save() async {
    await saveWithFeedback(
      () => api.config(
        device,
        MqttMsgId.CONFIG_MSG_ID_MQTT_SETTINGS,
        _buildPayload(),
      ),
    );
  }

  Future<void> _pickConnectMode() async {
    final picked = await showBottomPicker(
      context: context,
      options: _connectModeLabels,
      selectedIndex: _connectMode.clamp(0, _connectModeLabels.length - 1),
    );
    if (picked != null) setState(() => _connectMode = picked);
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Modify MQTT',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsNavRow(
                    title: 'Connect Mode',
                    trailing: _connectModeLabels[
                        _connectMode.clamp(0, _connectModeLabels.length - 1)],
                    onTap: _pickConnectMode,
                  ),
                ),
                SettingsCard(
                  child: Column(
                    children: [
                      SettingsWideTextField(
                        controller: _hostCtrl,
                        label: 'Host',
                      ),
                      const SettingsDivider(),
                      SettingsWideTextField(
                        controller: _portCtrl,
                        label: 'Port',
                        keyboardType: TextInputType.number,
                      ),
                      const SettingsDivider(),
                      SettingsWideTextField(
                        controller: _clientIdCtrl,
                        label: 'Client ID',
                      ),
                      const SettingsDivider(),
                      SettingsWideTextField(
                        controller: _usernameCtrl,
                        label: 'Username',
                      ),
                      const SettingsDivider(),
                      SettingsWideTextField(
                        controller: _passwordCtrl,
                        label: 'Password',
                        obscureText: true,
                      ),
                    ],
                  ),
                ),
                SettingsCard(
                  child: Column(
                    children: [
                      SettingsWideTextField(
                        controller: _subTopicCtrl,
                        label: 'Subscribe Topic',
                      ),
                      const SettingsDivider(),
                      SettingsWideTextField(
                        controller: _pubTopicCtrl,
                        label: 'Publish Topic',
                      ),
                      const SettingsDivider(),
                      SettingsSwitchRow(
                        label: 'Clean Session',
                        value: _cleanSession,
                        onChanged: (v) => setState(() => _cleanSession = v),
                      ),
                      const SettingsDivider(),
                      SettingsWideTextField(
                        controller: _keepAliveCtrl,
                        label: 'Keepalive',
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
                SettingsCard(
                  child: Column(
                    children: [
                      SettingsSwitchRow(
                        label: 'LWT Enable',
                        value: _lwtEnable,
                        onChanged: (v) => setState(() => _lwtEnable = v),
                      ),
                      if (_lwtEnable) ...[
                        const SettingsDivider(),
                        SettingsWideTextField(
                          controller: _lwtTopicCtrl,
                          label: 'LWT Topic',
                        ),
                        const SettingsDivider(),
                        SettingsWideTextField(
                          controller: _lwtPayloadCtrl,
                          label: 'LWT Payload',
                        ),
                        const SettingsDivider(),
                        SettingsSwitchRow(
                          label: 'LWT Retain',
                          value: _lwtRetain,
                          onChanged: (v) => setState(() => _lwtRetain = v),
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
