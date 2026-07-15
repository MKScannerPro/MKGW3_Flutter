import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../theme/device_detail_theme.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/cert_file_utils.dart';
import '../add/provision_common.dart';
import 'detail_mqtt_common.dart';

class ModifyNetworkV2Page extends StatefulWidget {
  const ModifyNetworkV2Page({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<ModifyNetworkV2Page> createState() => _ModifyNetworkV2PageState();
}

class _ModifyNetworkV2PageState extends State<ModifyNetworkV2Page>
    with MqttDetailPageMixin<ModifyNetworkV2Page> {
  @override
  GatewayDevice get device => widget.device;

  static const _networkLabels = ['ETH', 'WIFI', 'ETH>WIFI', 'WIFI>ETH'];
  static const _securityLabels = ['Personal', 'Enterprise'];

  int _networkType = 0;
  int _securityType = 0;
  int _eapType = 0;
  bool _verifyServer = false;
  bool _wifiDhcp = true;
  bool _ethDhcp = true;
  bool _loading = true;

  final _ssidCtrl = TextEditingController();
  final _wifiPwdCtrl = TextEditingController();
  final _eapUsernameCtrl = TextEditingController();
  final _eapPwdCtrl = TextEditingController();
  final _domainIdCtrl = TextEditingController();
  final _caUrlCtrl = TextEditingController();
  final _clientCertUrlCtrl = TextEditingController();
  final _clientKeyUrlCtrl = TextEditingController();
  final _wifiIpCtrl = TextEditingController();
  final _wifiMaskCtrl = TextEditingController();
  final _wifiGwCtrl = TextEditingController();
  final _wifiDnsCtrl = TextEditingController();
  final _ethIpCtrl = TextEditingController();
  final _ethMaskCtrl = TextEditingController();
  final _ethGwCtrl = TextEditingController();
  final _ethDnsCtrl = TextEditingController();

  bool get _showEth => _networkType == 0 || _networkType >= 2;
  bool get _showWifi => _networkType == 1 || _networkType >= 2;
  bool get _isEnterprise => _securityType != 0;
  bool get _isTls => _eapType == 2;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final c in [
      _ssidCtrl,
      _wifiPwdCtrl,
      _eapUsernameCtrl,
      _eapPwdCtrl,
      _domainIdCtrl,
      _caUrlCtrl,
      _clientCertUrlCtrl,
      _clientKeyUrlCtrl,
      _wifiIpCtrl,
      _wifiMaskCtrl,
      _wifiGwCtrl,
      _wifiDnsCtrl,
      _ethIpCtrl,
      _ethMaskCtrl,
      _ethGwCtrl,
      _ethDnsCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final netType = await api.read(device, MqttMsgId.READ_MSG_ID_NETWORK_TYPE);
      final wifi = await api.read(device, MqttMsgId.READ_MSG_ID_WIFI_SETTINGS);
      final wifiParams =
          await api.read(device, MqttMsgId.READ_MSG_ID_WIFI_PARAMS);
      final ethParams =
          await api.read(device, MqttMsgId.READ_MSG_ID_ETHERNET_PARAMS);
      if (!mounted) return;
      setState(() {
        _networkType = readInt(netType?['net_interface']).clamp(0, 3);
        _securityType = readInt(wifi?['security_type']);
        _eapType = readInt(wifi?['eap_type']).clamp(0, eapTypeOptions.length - 1);
        _ssidCtrl.text = readString(wifi?['ssid']);
        _wifiPwdCtrl.text = readString(wifi?['passwd']);
        _eapUsernameCtrl.text = readString(wifi?['eap_username']);
        _eapPwdCtrl.text = readString(wifi?['eap_passwd']);
        _domainIdCtrl.text = readString(wifi?['eap_id']);
        _verifyServer = readInt(wifi?['eap_verify_server']) == 1;
        _wifiDhcp = readInt(wifiParams?['dhcp_en']) == 1;
        _wifiIpCtrl.text = readString(wifiParams?['ip']);
        _wifiMaskCtrl.text = readString(wifiParams?['netmask']);
        _wifiGwCtrl.text = readString(wifiParams?['gw']);
        _wifiDnsCtrl.text = readString(wifiParams?['dns']);
        _ethDhcp = readInt(ethParams?['dhcp_en']) == 1;
        _ethIpCtrl.text = readString(ethParams?['ip']);
        _ethMaskCtrl.text = readString(ethParams?['netmask']);
        _ethGwCtrl.text = readString(ethParams?['gw']);
        _ethDnsCtrl.text = readString(ethParams?['dns']);
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Map<String, dynamic> _buildWifiSettingsPayload() {
    return {
      'security_type': _securityType,
      'ssid': _ssidCtrl.text.trim(),
      'passwd': _securityType == 0 ? _wifiPwdCtrl.text : '',
      'eap_type': _eapType,
      'eap_id': _isTls ? _domainIdCtrl.text.trim() : '',
      'eap_username': _isEnterprise ? _eapUsernameCtrl.text.trim() : '',
      'eap_passwd': _isEnterprise ? _eapPwdCtrl.text : '',
      'eap_verify_server': _verifyServer ? 1 : 0,
    };
  }

  bool _shouldSendCert() {
    if (!_isEnterprise) return false;
    final caUrl = _caUrlCtrl.text.trim();
    final certUrl = _clientCertUrlCtrl.text.trim();
    final keyUrl = _clientKeyUrlCtrl.text.trim();
    if (!_isTls) return caUrl.isNotEmpty;
    return caUrl.isNotEmpty || certUrl.isNotEmpty || keyUrl.isNotEmpty;
  }

  Future<bool> _saveEthParams() {
    return api.config(device, MqttMsgId.CONFIG_MSG_ID_ETHERNET_PARAMS, {
      'dhcp_en': _ethDhcp ? 1 : 0,
      'ip': _ethIpCtrl.text.trim(),
      'netmask': _ethMaskCtrl.text.trim(),
      'gw': _ethGwCtrl.text.trim(),
      'dns': _ethDnsCtrl.text.trim(),
    });
  }

  Future<bool> _saveWifiParams() {
    return api.config(device, MqttMsgId.CONFIG_MSG_ID_WIFI_PARAMS, {
      'dhcp_en': _wifiDhcp ? 1 : 0,
      'ip': _wifiIpCtrl.text.trim(),
      'netmask': _wifiMaskCtrl.text.trim(),
      'gw': _wifiGwCtrl.text.trim(),
      'dns': _wifiDnsCtrl.text.trim(),
    });
  }

  Future<bool> _saveWifiSettings() async {
    final wifiOk = await api.config(
      device,
      MqttMsgId.CONFIG_MSG_ID_WIFI_SETTINGS,
      _buildWifiSettingsPayload(),
    );
    if (!wifiOk) return false;
    if (!_shouldSendCert()) return true;
    return api.config(
      device,
      MqttMsgId.CONFIG_MSG_ID_WIFI_CERT_FILE,
      {
        'ca_url': _caUrlCtrl.text.trim(),
        'client_cert_url': _clientCertUrlCtrl.text.trim(),
        'client_key_url': _clientKeyUrlCtrl.text.trim(),
      },
    );
  }

  Future<void> _save() async {
    await saveWithFeedback(() async {
      final typeOk = await api.config(
        device,
        MqttMsgId.CONFIG_MSG_ID_NETWORK_TYPE,
        {'net_interface': _networkType},
      );
      if (!typeOk) return false;

      if (_networkType != 1) {
        final ethOk = await _saveEthParams();
        if (!ethOk) return false;
        if (_networkType == 0) return true;
      }

      if (_showWifi) {
        final wifiParamsOk = await _saveWifiParams();
        if (!wifiParamsOk) return false;
        return _saveWifiSettings();
      }

      return true;
    });
  }

  Future<void> _pickNetwork() async {
    final picked = await showBottomPicker(
      context: context,
      options: _networkLabels,
      selectedIndex: _networkType,
    );
    if (picked != null) setState(() => _networkType = picked);
  }

  Future<void> _pickSecurity() async {
    final picked = await showBottomPicker(
      context: context,
      options: _securityLabels,
      selectedIndex: _securityType,
    );
    if (picked != null) setState(() => _securityType = picked);
  }

  Future<void> _pickEapType() async {
    final picked = await showBottomPicker(
      context: context,
      options: eapTypeOptions,
      selectedIndex: _eapType,
    );
    if (picked != null) setState(() => _eapType = picked);
  }

  Widget _ipPanel({
    required String title,
    required bool dhcp,
    required ValueChanged<bool> onDhcpChanged,
    required TextEditingController ip,
    required TextEditingController mask,
    required TextEditingController gw,
    required TextEditingController dns,
  }) {
    return SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: DeviceDetailTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          SettingsSwitchRow(
            label: 'DHCP',
            value: dhcp,
            onChanged: onDhcpChanged,
          ),
          if (!dhcp) ...[
            const SettingsDivider(),
            SettingsWideTextField(controller: ip, label: 'IP'),
            const SettingsDivider(),
            SettingsWideTextField(controller: mask, label: 'Mask'),
            const SettingsDivider(),
            SettingsWideTextField(controller: gw, label: 'Gateway'),
            const SettingsDivider(),
            SettingsWideTextField(controller: dns, label: 'DNS'),
          ],
        ],
      ),
    );
  }

  Widget _wifiSettingsCard() {
    return SettingsCard(
      child: Column(
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'WiFi',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: DeviceDetailTheme.textPrimary,
              ),
            ),
          ),
          const SettingsDivider(),
          SettingsNavRow(
            title: 'Security',
            trailing: _securityLabels[_securityType],
            onTap: _pickSecurity,
          ),
          const SettingsDivider(),
          SettingsWideTextField(
            controller: _ssidCtrl,
            label: 'SSID',
          ),
          if (!_isEnterprise) ...[
            const SettingsDivider(),
            SettingsWideTextField(
              controller: _wifiPwdCtrl,
              label: 'Password',
              obscureText: true,
            ),
          ],
          if (_isEnterprise) ...[
            const SettingsDivider(),
            SettingsNavRow(
              title: 'EAP Type',
              trailing: eapTypeOptions[_eapType],
              onTap: _pickEapType,
            ),
            if (!_isTls) ...[
              const SettingsDivider(),
              SettingsWideTextField(
                controller: _eapUsernameCtrl,
                label: 'EAP Username',
              ),
              const SettingsDivider(),
              SettingsWideTextField(
                controller: _eapPwdCtrl,
                label: 'EAP Password',
                obscureText: true,
              ),
              const SettingsDivider(),
              SettingsSwitchRow(
                label: 'Verify Server',
                value: _verifyServer,
                onChanged: (v) => setState(() => _verifyServer = v),
              ),
            ],
            if (_isTls) ...[
              const SettingsDivider(),
              SettingsWideTextField(
                controller: _domainIdCtrl,
                label: 'Domain ID',
              ),
            ],
            if (_isTls || _verifyServer) ...[
              const SettingsDivider(),
              SettingsWideTextField(
                controller: _caUrlCtrl,
                label: 'CA URL',
              ),
            ],
            if (_isTls) ...[
              const SettingsDivider(),
              SettingsWideTextField(
                controller: _clientCertUrlCtrl,
                label: 'Client Cert URL',
              ),
              const SettingsDivider(),
              SettingsWideTextField(
                controller: _clientKeyUrlCtrl,
                label: 'Client Key URL',
              ),
            ],
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Modify Network',
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: SettingsNavRow(
                    title: 'Network Priority',
                    trailing: _networkLabels[_networkType],
                    onTap: _pickNetwork,
                  ),
                ),
                if (_showWifi) _wifiSettingsCard(),
                if (_showWifi)
                  _ipPanel(
                    title: 'WiFi IP',
                    dhcp: _wifiDhcp,
                    onDhcpChanged: (v) => setState(() => _wifiDhcp = v),
                    ip: _wifiIpCtrl,
                    mask: _wifiMaskCtrl,
                    gw: _wifiGwCtrl,
                    dns: _wifiDnsCtrl,
                  ),
                if (_showEth)
                  _ipPanel(
                    title: 'Ethernet IP',
                    dhcp: _ethDhcp,
                    onDhcpChanged: (v) => setState(() => _ethDhcp = v),
                    ip: _ethIpCtrl,
                    mask: _ethMaskCtrl,
                    gw: _ethGwCtrl,
                    dns: _ethDnsCtrl,
                  ),
              ],
            ),
    );
  }
}
