import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../add/provision_common.dart';
import 'detail_mqtt_common.dart';

class ModifyNetworkV1Page extends StatefulWidget {
  const ModifyNetworkV1Page({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<ModifyNetworkV1Page> createState() => _ModifyNetworkV1PageState();
}

class _ModifyNetworkV1PageState extends State<ModifyNetworkV1Page>
    with MqttDetailPageMixin<ModifyNetworkV1Page> {
  @override
  GatewayDevice get device => widget.device;

  static const _networkLabels = ['Ethernet', 'WiFi'];

  int _networkType = 0;
  bool _wifiDhcp = true;
  bool _ethDhcp = true;
  bool _loading = true;

  final _ssidCtrl = TextEditingController();
  final _wifiPwdCtrl = TextEditingController();
  final _wifiIpCtrl = TextEditingController();
  final _wifiMaskCtrl = TextEditingController();
  final _wifiGwCtrl = TextEditingController();
  final _wifiDnsCtrl = TextEditingController();
  final _ethIpCtrl = TextEditingController();
  final _ethMaskCtrl = TextEditingController();
  final _ethGwCtrl = TextEditingController();
  final _ethDnsCtrl = TextEditingController();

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
        _networkType = readInt(netType?['net_interface']).clamp(0, 1);
        _ssidCtrl.text = readString(wifi?['ssid']);
        _wifiPwdCtrl.text = readString(wifi?['passwd']);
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

  Future<void> _save() async {
    await saveWithFeedback(() async {
      final typeOk = await api.config(
        device,
        MqttMsgId.CONFIG_MSG_ID_NETWORK_TYPE,
        {'net_interface': _networkType},
      );
      if (!typeOk) return false;

      if (_networkType == 1) {
        final wifiOk = await api.config(
          device,
          MqttMsgId.CONFIG_MSG_ID_WIFI_SETTINGS,
          {
            'ssid': _ssidCtrl.text.trim(),
            'passwd': _wifiPwdCtrl.text,
            'security_type': 0,
          },
        );
        if (!wifiOk) return false;
        return api.config(device, MqttMsgId.CONFIG_MSG_ID_WIFI_PARAMS, {
          'dhcp_en': _wifiDhcp ? 1 : 0,
          'ip': _wifiIpCtrl.text.trim(),
          'netmask': _wifiMaskCtrl.text.trim(),
          'gw': _wifiGwCtrl.text.trim(),
          'dns': _wifiDnsCtrl.text.trim(),
        });
      }

      return api.config(device, MqttMsgId.CONFIG_MSG_ID_ETHERNET_PARAMS, {
        'dhcp_en': _ethDhcp ? 1 : 0,
        'ip': _ethIpCtrl.text.trim(),
        'netmask': _ethMaskCtrl.text.trim(),
        'gw': _ethGwCtrl.text.trim(),
        'dns': _ethDnsCtrl.text.trim(),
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

  Widget _ipFields({
    required bool dhcp,
    required ValueChanged<bool> onDhcp,
    required TextEditingController ip,
    required TextEditingController mask,
    required TextEditingController gw,
    required TextEditingController dns,
  }) {
    return Column(
      children: [
        SettingsSwitchRow(
          label: 'DHCP',
          value: dhcp,
          onChanged: onDhcp,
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
                          controller: _wifiPwdCtrl,
                          label: 'Password',
                          obscureText: true,
                        ),
                      ],
                    ),
                  ),
                  SettingsCard(
                    child: _ipFields(
                      dhcp: _wifiDhcp,
                      onDhcp: (v) => setState(() => _wifiDhcp = v),
                      ip: _wifiIpCtrl,
                      mask: _wifiMaskCtrl,
                      gw: _wifiGwCtrl,
                      dns: _wifiDnsCtrl,
                    ),
                  ),
                ] else
                  SettingsCard(
                    child: _ipFields(
                      dhcp: _ethDhcp,
                      onDhcp: (v) => setState(() => _ethDhcp = v),
                      ip: _ethIpCtrl,
                      mask: _ethMaskCtrl,
                      gw: _ethGwCtrl,
                      dns: _ethDnsCtrl,
                    ),
                  ),
              ],
            ),
    );
  }
}
