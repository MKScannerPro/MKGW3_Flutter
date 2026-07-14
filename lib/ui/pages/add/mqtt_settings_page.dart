import 'package:flutter/material.dart';
import 'package:mkgw3_flutter/ble/mkgw3.dart';
import 'package:mkgw3_flutter/ble/mkgw3_params_key.dart';

import '../../../mqtt/mqtt_config.dart';
import '../../../mqtt/mqtt_message.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import 'ble_param_utils.dart';
import 'provision_common.dart';

class MqttSettingsPage extends StatefulWidget {
  const MqttSettingsPage({
    super.key,
    required this.session,
    required this.deviceMac,
  });

  final Mkgw3DeviceSession session;
  final String deviceMac;

  @override
  State<MqttSettingsPage> createState() => _MqttSettingsPageState();
}

class _MqttSettingsPageState extends State<MqttSettingsPage>
    with ProvisionDisconnectMixin<MqttSettingsPage> {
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

  bool _cleanSession = true;
  bool _lwtEnable = false;
  bool _lwtRetain = false;
  int _qos = 0;
  int _lwtQos = 0;
  int _connectMode = 0;
  bool _loading = true;

  static const _connectModeLabels = ['TCP', 'TLS', 'Mutual TLS'];

  @override
  Mkgw3DeviceSession get provisionSession => widget.session;

  @override
  void initState() {
    super.initState();
    _prefillTopics();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _prefillTopics() {
    final mac = widget.deviceMac.toLowerCase();
    _subTopicCtrl.text = MqttMessage.defaultSendTopic(mac);
    _pubTopicCtrl.text = MqttMessage.defaultReceiveTopic(mac);
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _clientIdCtrl.dispose();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    _subTopicCtrl.dispose();
    _pubTopicCtrl.dispose();
    _lwtTopicCtrl.dispose();
    _lwtPayloadCtrl.dispose();
    _keepAliveCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      await runProvisionTask(context, () async {
        final host = readString(
          await readParam(widget.session, Mkgw3ParamsKey.mqttHost),
        );
        final port = readU16(
          await readParam(widget.session, Mkgw3ParamsKey.mqttPort),
        );
        final clientId = readString(
          await readParam(widget.session, Mkgw3ParamsKey.mqttClientId),
        );
        final username = readString(
          await readParam(widget.session, Mkgw3ParamsKey.mqttUsername),
        );
        final password = readString(
          await readParam(widget.session, Mkgw3ParamsKey.mqttPassword),
        );
        final clean = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.mqttCleanSession),
        );
        final keepAlive = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.mqttKeepAlive),
        );
        final qos = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.mqttQos),
        );
        final sub = readString(
          await readParam(widget.session, Mkgw3ParamsKey.mqttSubscribeTopic),
        );
        final pub = readString(
          await readParam(widget.session, Mkgw3ParamsKey.mqttPublishTopic),
        );
        final lwtEnable = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.mqttLwtEnable),
        );
        final lwtQos = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.mqttLwtQos),
        );
        final lwtRetain = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.mqttLwtRetain),
        );
        final lwtTopic = readString(
          await readParam(widget.session, Mkgw3ParamsKey.mqttLwtTopic),
        );
        final lwtPayload = readString(
          await readParam(widget.session, Mkgw3ParamsKey.mqttLwtPayload),
        );
        final connectMode = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.mqttConnectMode),
        );

        if (!mounted) return;
        setState(() {
          _hostCtrl.text = host;
          _portCtrl.text = port > 0 ? '$port' : '';
          _clientIdCtrl.text = clientId;
          _usernameCtrl.text = username;
          _passwordCtrl.text = password;
          if (sub.isNotEmpty) _subTopicCtrl.text = sub;
          if (pub.isNotEmpty) _pubTopicCtrl.text = pub;
          _cleanSession = clean == 1;
          _keepAliveCtrl.text = keepAlive > 0 ? '$keepAlive' : '60';
          _qos = qos;
          _lwtEnable = lwtEnable == 1;
          _lwtQos = lwtQos;
          _lwtRetain = lwtRetain == 1;
          _lwtTopicCtrl.text = lwtTopic;
          _lwtPayloadCtrl.text = lwtPayload;
          _connectMode = connectMode.clamp(0, 2);
          _loading = false;
        });
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final host = _hostCtrl.text.trim();
    if (host.isEmpty) {
      showProvisionSnack(context, 'MQTT host is required');
      return;
    }
    final port = int.tryParse(_portCtrl.text.trim()) ?? 1883;
    final keepAlive = int.tryParse(_keepAliveCtrl.text.trim()) ?? 60;

    try {
      await runProvisionTask(context, () async {
        final checks = <Future<bool>>[
          widget.session.setMqttHost(host),
          widget.session.setMqttPort(port),
          widget.session.setMqttClientId(_clientIdCtrl.text.trim()),
          widget.session.setMqttUsername(_usernameCtrl.text.trim()),
          widget.session.setMqttPassword(_passwordCtrl.text),
          widget.session.setMqttCleanSession(_cleanSession ? 1 : 0),
          widget.session.setMqttKeepAlive(keepAlive),
          widget.session.setMqttQos(_qos),
          widget.session.setMqttSubscribeTopic(_subTopicCtrl.text.trim()),
          widget.session.setMqttPublishTopic(_pubTopicCtrl.text.trim()),
          widget.session.setMqttLwtEnable(_lwtEnable ? 1 : 0),
          widget.session.setMqttLwtQos(_lwtQos),
          widget.session.setMqttLwtRetain(_lwtRetain ? 1 : 0),
          widget.session.setMqttLwtTopic(_lwtTopicCtrl.text.trim()),
          widget.session.setMqttLwtPayload(_lwtPayloadCtrl.text.trim()),
          widget.session.setMqttConnectMode(_connectMode),
        ];
        final results = await Future.wait(checks);
        if (results.any((ok) => !ok)) {
          throw Mkgw3BleException('MQTT setup failed');
        }

        final config = MqttConfig(
          host: host,
          port: '$port',
          clientId: _clientIdCtrl.text.trim(),
          username: _usernameCtrl.text.trim(),
          password: _passwordCtrl.text,
          cleanSession: _cleanSession,
          keepAlive: keepAlive,
          qos: _qos,
          topicSubscribe: _subTopicCtrl.text.trim(),
          topicPublish: _pubTopicCtrl.text.trim(),
          lwtEnable: _lwtEnable,
          lwtQos: _lwtQos,
          lwtRetain: _lwtRetain,
          lwtTopic: _lwtTopicCtrl.text.trim(),
          lwtPayload: _lwtPayloadCtrl.text.trim(),
          connectMode: _connectMode,
          deviceName: widget.session.deviceInfo.name,
          staMac: widget.deviceMac.toUpperCase(),
        );

        if (!mounted) return;
        showProvisionSnack(context, 'Setup succeed!');
        Navigator.of(context).pop(config);
      });
    } on Mkgw3BleException catch (e) {
      showProvisionSnack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'MQTT Settings',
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
                    ],
                  ),
                ),
                SettingsCard(
                  child: Column(
                    children: [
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
                      SettingsSwitchRow(
                        label: 'Clean Session',
                        value: _cleanSession,
                        onChanged: (v) => setState(() => _cleanSession = v),
                      ),
                      const SettingsDivider(),
                      SettingsWideTextField(
                        controller: _keepAliveCtrl,
                        label: 'Keepalive (s)',
                        keyboardType: TextInputType.number,
                      ),
                      const SettingsDivider(),
                      SettingsNavRow(
                        title: 'QoS',
                        trailing: '$_qos',
                        onTap: () async {
                          final picked = await showBottomPicker(
                            context: context,
                            options: const ['0', '1', '2'],
                            selectedIndex: _qos,
                          );
                          if (picked != null) {
                            setState(() => _qos = picked);
                          }
                        },
                      ),
                      const SettingsDivider(),
                      SettingsNavRow(
                        title: 'Connect Mode',
                        trailing: _connectModeLabels[_connectMode],
                        onTap: () async {
                          final picked = await showBottomPicker(
                            context: context,
                            options: _connectModeLabels,
                            selectedIndex: _connectMode,
                          );
                          if (picked != null) {
                            setState(() => _connectMode = picked);
                          }
                        },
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
                        SettingsNavRow(
                          title: 'LWT QoS',
                          trailing: '$_lwtQos',
                          onTap: () async {
                            final picked = await showBottomPicker(
                              context: context,
                              options: const ['0', '1', '2'],
                              selectedIndex: _lwtQos,
                            );
                            if (picked != null) {
                              setState(() => _lwtQos = picked);
                            }
                          },
                        ),
                        const SettingsDivider(),
                        SettingsSwitchRow(
                          label: 'LWT Retain',
                          value: _lwtRetain,
                          onChanged: (v) => setState(() => _lwtRetain = v),
                        ),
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
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
