import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../mqtt/mqtt_config.dart';
import '../../services/app_controller.dart';
import '../theme/device_detail_theme.dart';
import '../widgets/device_detail/bottom_picker_dialog.dart';
import '../widgets/device_detail/settings_widgets.dart';
import 'add/cert_file_utils.dart';

const _connectModeLabels = <String>[
  'TCP',
  'TCP + CA signed server certificate',
  'TCP + CA certificate',
  'TCP + Self signed certificates',
];

class AppMqttSettingsPage extends StatefulWidget {
  const AppMqttSettingsPage({super.key});

  @override
  State<AppMqttSettingsPage> createState() => _AppMqttSettingsPageState();
}

class _AppMqttSettingsPageState extends State<AppMqttSettingsPage> {
  late final AppController _controller;

  late final TextEditingController _hostController;
  late final TextEditingController _portController;
  late final TextEditingController _clientIdController;
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late final TextEditingController _keepAliveController;
  late final TextEditingController _subscribeTopicController;
  late final TextEditingController _publishTopicController;

  String _caPath = '';
  String _clientKeyPath = '';
  String _clientCertPath = '';

  bool _cleanSession = true;
  int _qos = 0;
  int _connectMode = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controller = AppController.instance;
    final config = _controller.appMqttConfig ?? _defaultConfig();
    _hostController = TextEditingController(text: config.host);
    _portController = TextEditingController(text: config.port);
    _clientIdController = TextEditingController(text: config.clientId);
    _usernameController = TextEditingController(text: config.username);
    _passwordController = TextEditingController(text: config.password);
    _keepAliveController = TextEditingController(text: '${config.keepAlive}');
    _subscribeTopicController =
        TextEditingController(text: config.topicSubscribe);
    _publishTopicController =
        TextEditingController(text: config.topicPublish);
    _caPath = config.caPath;
    _clientKeyPath = config.clientKeyPath;
    _clientCertPath = config.clientCertPath;
    _cleanSession = config.cleanSession;
    _qos = config.qos;
    _connectMode = config.connectMode.clamp(0, 3);
  }

  MqttConfig _defaultConfig() {
    final suffix = Random()
        .nextInt(0xFFFFFFFF)
        .toRadixString(16)
        .padLeft(8, '0')
        .toUpperCase();
    return MqttConfig(
      host: '47.104.81.55',
      port: '1883',
      clientId: 'MK_$suffix',
    );
  }

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    _clientIdController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _keepAliveController.dispose();
    _subscribeTopicController.dispose();
    _publishTopicController.dispose();
    super.dispose();
  }

  Future<void> _pickQos() async {
    final selected = await showBottomPicker(
      context: context,
      options: const ['0', '1', '2'],
      selectedIndex: _qos,
    );
    if (selected == null) return;
    setState(() => _qos = selected);
  }

  Future<void> _pickConnectMode() async {
    final selected = await showBottomPicker(
      context: context,
      options: _connectModeLabels,
      selectedIndex: _connectMode,
    );
    if (selected == null) return;
    setState(() => _connectMode = selected);
  }

  Future<void> _pickCaFile() async {
    final path = await pickCertFile();
    if (path == null) return;
    setState(() => _caPath = path);
  }

  Future<void> _pickClientCertFile() async {
    final path = await pickCertFile();
    if (path == null) return;
    setState(() => _clientCertPath = path);
  }

  Future<void> _pickClientKeyFile() async {
    final path = await pickCertFile();
    if (path == null) return;
    setState(() => _clientKeyPath = path);
  }

  bool _validate() {
    final host = _hostController.text.replaceAll(' ', '');
    final portText = _portController.text.trim();
    final clientId = _clientIdController.text.replaceAll(' ', '');
    final subscribe = _subscribeTopicController.text.replaceAll(' ', '');
    final publish = _publishTopicController.text.replaceAll(' ', '');
    final keepAlive = int.tryParse(_keepAliveController.text.trim()) ?? 0;

    if (host.isEmpty) {
      _showMessage('Host is required');
      return false;
    }
    if (portText.isEmpty) {
      _showMessage('Port is required');
      return false;
    }
    final port = int.tryParse(portText);
    if (port == null || port < 1 || port > 65535) {
      _showMessage('Port must be between 1 and 65535');
      return false;
    }
    if (clientId.isEmpty) {
      _showMessage('Client Id is required');
      return false;
    }
    if (keepAlive < 10 || keepAlive > 120) {
      _showMessage('Keep Alive must be between 10 and 120');
      return false;
    }
    if (publish.isNotEmpty && subscribe.isNotEmpty && publish == subscribe) {
      _showMessage("Subscribed and published topic can't be same !");
      return false;
    }
    if (_connectMode == 2 && _caPath.isEmpty) {
      _showMessage('CA certificate file is required');
      return false;
    }
    if (_connectMode == 3) {
      if (_caPath.isEmpty) {
        _showMessage('CA certificate file is required');
        return false;
      }
      if (_clientCertPath.isEmpty) {
        _showMessage('Client certificate file is required');
        return false;
      }
      if (_clientKeyPath.isEmpty) {
        _showMessage('Client key file is required');
        return false;
      }
    }
    return true;
  }

  MqttConfig _buildConfig() {
    // APP MQTT settings do not expose LWT (aligned with Android SetAppMQTT).
    return MqttConfig(
      host: _hostController.text.replaceAll(' ', ''),
      port: _portController.text.trim(),
      clientId: _clientIdController.text.replaceAll(' ', ''),
      username: _usernameController.text,
      password: _passwordController.text,
      cleanSession: _cleanSession,
      qos: _qos,
      keepAlive: int.tryParse(_keepAliveController.text.trim()) ?? 60,
      topicSubscribe: _subscribeTopicController.text.replaceAll(' ', ''),
      topicPublish: _publishTopicController.text.replaceAll(' ', ''),
      lwtEnable: false,
      lwtRetain: false,
      lwtQos: 1,
      lwtTopic: '',
      lwtPayload: '',
      connectMode: _connectMode,
      caPath: _connectMode >= 2 ? _caPath : '',
      clientKeyPath: _connectMode >= 3 ? _clientKeyPath : '',
      clientCertPath: _connectMode >= 3 ? _clientCertPath : '',
    );
  }

  Future<void> _saveAndConnect() async {
    if (_saving || !_validate()) return;
    setState(() => _saving = true);
    try {
      final config = _buildConfig();
      await _controller.saveAppMqttConfig(config);
      await _controller.reconnectMqtt();
      if (!mounted) return;
      if (_controller.mqttService.isConnected) {
        _showMessage('Connected successfully');
        Navigator.of(context).pop();
      } else {
        _showMessage('MQTT connect failed');
      }
    } catch (error) {
      if (mounted) {
        _showMessage('MQTT connect failed: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Settings for APP',
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _SectionTitle('Broker Setting'),
                  SettingsCard(
                    child: Column(
                      children: [
                        _MqttStringField(
                          label: 'Host',
                          controller: _hostController,
                          hint: '1-64 Characters',
                        ),
                        const SettingsDivider(),
                        _MqttStringField(
                          label: 'Port',
                          controller: _portController,
                          hint: '1-65535',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                        const SettingsDivider(),
                        _MqttStringField(
                          label: 'Client Id',
                          controller: _clientIdController,
                          hint: '1-64 Characters',
                        ),
                      ],
                    ),
                  ),
                  const _SectionTitle('General'),
                  SettingsCard(
                    child: Column(
                      children: [
                        SettingsSwitchRow(
                          label: 'Clean Session',
                          value: _cleanSession,
                          onChanged: (value) =>
                              setState(() => _cleanSession = value),
                        ),
                        const SettingsDivider(),
                        SettingsNavRow(
                          title: 'QoS',
                          trailing: '$_qos',
                          onTap: _pickQos,
                        ),
                        const SettingsDivider(),
                        SettingsLabelRow(
                          label: 'Keepalive',
                          child: SettingsTextField(
                            controller: _keepAliveController,
                            hint: '10~120',
                            maxLength: 3,
                            suffix: 's',
                            width: 90,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const _SectionTitle('User'),
                  SettingsCard(
                    child: Column(
                      children: [
                        _MqttStringField(
                          label: 'Username',
                          controller: _usernameController,
                        ),
                        const SettingsDivider(),
                        _MqttStringField(
                          label: 'Password',
                          controller: _passwordController,
                          obscureText: true,
                        ),
                      ],
                    ),
                  ),
                  const _SectionTitle('Topics'),
                  SettingsCard(
                    child: Column(
                      children: [
                        _MqttStringField(
                          label: 'Subscribe topic',
                          controller: _subscribeTopicController,
                        ),
                        const SettingsDivider(),
                        _MqttStringField(
                          label: 'Publish topic',
                          controller: _publishTopicController,
                        ),
                      ],
                    ),
                  ),
                  const _SectionTitle('Connect mode'),
                  SettingsCard(
                    child: Column(
                      children: [
                        SettingsNavRow(
                          title: 'Connect mode',
                          trailing: _connectModeLabels[_connectMode],
                          onTap: _pickConnectMode,
                        ),
                        if (_connectMode == 2) ...[
                          const SettingsDivider(),
                          CertFileSelectRow(
                            label: 'CA Certificate',
                            fileName: fileNameOf(_caPath),
                            onSelect: _pickCaFile,
                          ),
                        ],
                        if (_connectMode == 3) ...[
                          const SettingsDivider(),
                          CertFileSelectRow(
                            label: 'CA Certificate',
                            fileName: fileNameOf(_caPath),
                            onSelect: _pickCaFile,
                          ),
                          const SettingsDivider(),
                          CertFileSelectRow(
                            label: 'Client Certificate',
                            fileName: fileNameOf(_clientCertPath),
                            onSelect: _pickClientCertFile,
                          ),
                          const SettingsDivider(),
                          CertFileSelectRow(
                            label: 'Client Key',
                            fileName: fileNameOf(_clientKeyPath),
                            onSelect: _pickClientKeyFile,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DeviceDetailTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  onPressed: _saving ? null : _saveAndConnect,
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Save & Connect',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: DeviceDetailTheme.textPrimary,
        ),
      ),
    );
  }
}

class _MqttStringField extends StatelessWidget {
  const _MqttStringField({
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.inputFormatters,
    this.obscureText = false,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    return SettingsLabelRow(
      label: label,
      child: SizedBox(
        width: 180,
        child: TextField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          textAlign: TextAlign.end,
          decoration: InputDecoration(
            hintText: hint,
            isDense: true,
            border: const UnderlineInputBorder(),
          ),
        ),
      ),
    );
  }
}
