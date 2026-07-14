import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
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

  static const _networkLabels = ['Ethernet', 'WiFi', '4G'];

  int _networkType = 0;
  int _securityType = 0;
  bool _dhcp = true;
  bool _loading = true;

  final _ssidCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();
  final _ipCtrl = TextEditingController();
  final _maskCtrl = TextEditingController();
  final _gwCtrl = TextEditingController();
  final _dnsCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final c in [
      _ssidCtrl,
      _pwdCtrl,
      _ipCtrl,
      _maskCtrl,
      _gwCtrl,
      _dnsCtrl,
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
      if (!mounted) return;
      setState(() {
        _networkType = readInt(netType?['net_interface']).clamp(0, 2);
        _securityType = readInt(wifi?['security_type']);
        _ssidCtrl.text = readString(wifi?['ssid']);
        _pwdCtrl.text = readString(wifi?['passwd']);
        _dhcp = readInt(wifiParams?['dhcp_en']) == 1;
        _ipCtrl.text = readString(wifiParams?['ip']);
        _maskCtrl.text = readString(wifiParams?['netmask']);
        _gwCtrl.text = readString(wifiParams?['gw']);
        _dnsCtrl.text = readString(wifiParams?['dns']);
        _loading = false;
      });
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    await saveWithFeedback(() async {
      final typeOk = await api.config(
        device,
        MqttMsgId.CONFIG_MSG_ID_NETWORK_TYPE,
        {'net_interface': _networkType},
      );
      if (!typeOk) return false;
      if (_networkType != 1) return true;

      final wifiOk = await api.config(
        device,
        MqttMsgId.CONFIG_MSG_ID_WIFI_SETTINGS,
        {
          'ssid': _ssidCtrl.text.trim(),
          'passwd': _pwdCtrl.text,
          'security_type': _securityType,
        },
      );
      if (!wifiOk) return false;
      return api.config(device, MqttMsgId.CONFIG_MSG_ID_WIFI_PARAMS, {
        'dhcp_en': _dhcp ? 1 : 0,
        'ip': _ipCtrl.text.trim(),
        'netmask': _maskCtrl.text.trim(),
        'gw': _gwCtrl.text.trim(),
        'dns': _dnsCtrl.text.trim(),
      });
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
                    title: 'Network Type',
                    trailing: _networkLabels[_networkType],
                    onTap: _pickNetwork,
                  ),
                ),
                if (_networkType == 1) ...[
                  SettingsCard(
                    child: Column(
                      children: [
                        SettingsWideTextField(
                          controller: _ssidCtrl,
                          label: 'SSID',
                        ),
                        const SettingsDivider(),
                        SettingsWideTextField(
                          controller: _pwdCtrl,
                          label: 'Password',
                          obscureText: true,
                        ),
                        const SettingsDivider(),
                        SettingsSwitchRow(
                          label: 'DHCP',
                          value: _dhcp,
                          onChanged: (v) => setState(() => _dhcp = v),
                        ),
                        if (!_dhcp) ...[
                          const SettingsDivider(),
                          SettingsWideTextField(
                            controller: _ipCtrl,
                            label: 'IP',
                          ),
                          const SettingsDivider(),
                          SettingsWideTextField(
                            controller: _maskCtrl,
                            label: 'Mask',
                          ),
                          const SettingsDivider(),
                          SettingsWideTextField(
                            controller: _gwCtrl,
                            label: 'Gateway',
                          ),
                          const SettingsDivider(),
                          SettingsWideTextField(
                            controller: _dnsCtrl,
                            label: 'DNS',
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
