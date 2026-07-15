import 'package:flutter/material.dart';
import 'package:mkgw3_flutter/ble/mkgw3.dart';
import 'package:mkgw3_flutter/ble/mkgw3_params_key.dart';

import '../../theme/device_detail_theme.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import 'ble_param_utils.dart';
import 'cert_file_utils.dart';
import 'nearby_wifi_page.dart';
import 'provision_common.dart';

class NetworkSettingsV2Page extends StatefulWidget {
  const NetworkSettingsV2Page({
    super.key,
    required this.session,
    required this.isFirstConfig,
  });

  final Mkgw3DeviceSession session;
  final bool isFirstConfig;

  @override
  State<NetworkSettingsV2Page> createState() => _NetworkSettingsV2PageState();
}

class _NetworkSettingsV2PageState extends State<NetworkSettingsV2Page>
    with ProvisionDisconnectMixin<NetworkSettingsV2Page> {
  static const _networkLabels = ['ETH', 'WIFI', 'ETH>WIFI', 'WIFI>ETH'];

  int _networkType = 0;
  int _securityType = 0;
  int _eapType = 0;
  bool _verifyServer = false;
  bool _wifiDhcp = true;
  bool _ethDhcp = true;
  bool _loading = true;

  String _caPath = '';
  String _clientCertPath = '';
  String _clientKeyPath = '';

  final _ssidCtrl = TextEditingController();
  final _wifiPwdCtrl = TextEditingController();
  final _eapUsernameCtrl = TextEditingController();
  final _eapPwdCtrl = TextEditingController();
  final _domainIdCtrl = TextEditingController();
  final _wifiIpCtrl = TextEditingController();
  final _wifiMaskCtrl = TextEditingController();
  final _wifiGwCtrl = TextEditingController();
  final _wifiDnsCtrl = TextEditingController();
  final _ethIpCtrl = TextEditingController();
  final _ethMaskCtrl = TextEditingController();
  final _ethGwCtrl = TextEditingController();
  final _ethDnsCtrl = TextEditingController();

  @override
  Mkgw3DeviceSession get provisionSession => widget.session;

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
    _ssidCtrl.dispose();
    _wifiPwdCtrl.dispose();
    _eapUsernameCtrl.dispose();
    _eapPwdCtrl.dispose();
    _domainIdCtrl.dispose();
    _wifiIpCtrl.dispose();
    _wifiMaskCtrl.dispose();
    _wifiGwCtrl.dispose();
    _wifiDnsCtrl.dispose();
    _ethIpCtrl.dispose();
    _ethMaskCtrl.dispose();
    _ethGwCtrl.dispose();
    _ethDnsCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      await runProvisionTask(context, () async {
        _networkType = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.networkType),
        ).clamp(0, 3);
        _securityType = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.wifiSecurityType),
        );
        _ssidCtrl.text = readString(
          await readParam(widget.session, Mkgw3ParamsKey.wifiSsid),
        );
        _wifiPwdCtrl.text = readString(
          await readParam(widget.session, Mkgw3ParamsKey.wifiPassword),
        );
        _eapType = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.wifiEapType),
        ).clamp(0, eapTypeOptions.length - 1);
        _eapUsernameCtrl.text = readString(
          await readParam(widget.session, Mkgw3ParamsKey.wifiEapUsername),
        );
        _eapPwdCtrl.text = readString(
          await readParam(widget.session, Mkgw3ParamsKey.wifiEapPassword),
        );
        _domainIdCtrl.text = readString(
          await readParam(widget.session, Mkgw3ParamsKey.wifiEapDomainId),
        );
        _verifyServer = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.wifiEapVerifyService),
        ) == 1;
        _wifiDhcp = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.wifiDhcp),
        ) == 1;
        _ethDhcp = readU8(
          await readParam(widget.session, Mkgw3ParamsKey.ethernetDhcp),
        ) == 1;

        final wifiIp = parseIpInfo(
          await readParam(widget.session, Mkgw3ParamsKey.wifiIpInfo),
        );
        _wifiIpCtrl.text = wifiIp.ip;
        _wifiMaskCtrl.text = wifiIp.mask;
        _wifiGwCtrl.text = wifiIp.gateway;
        _wifiDnsCtrl.text = wifiIp.dns;

        final ethIp = parseIpInfo(
          await readParam(widget.session, Mkgw3ParamsKey.ethernetIpInfo),
        );
        _ethIpCtrl.text = ethIp.ip;
        _ethMaskCtrl.text = ethIp.mask;
        _ethGwCtrl.text = ethIp.gateway;
        _ethDnsCtrl.text = ethIp.dns;

        if (mounted) setState(() => _loading = false);
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _searchWifi() async {
    final ssid = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => NearbyWifiPage(session: widget.session),
      ),
    );
    if (ssid != null && ssid.isNotEmpty) {
      setState(() => _ssidCtrl.text = ssid);
    }
  }

  Future<void> _pickEapType() async {
    final picked = await showBottomPicker(
      context: context,
      options: eapTypeOptions,
      selectedIndex: _eapType,
    );
    if (picked != null) {
      setState(() => _eapType = picked);
    }
  }

  Future<void> _pickCaFile() async {
    final path = await pickCertFile();
    if (path != null && mounted) {
      setState(() => _caPath = path);
    }
  }

  Future<void> _pickClientCertFile() async {
    final path = await pickCertFile();
    if (path != null && mounted) {
      setState(() => _clientCertPath = path);
    }
  }

  Future<void> _pickClientKeyFile() async {
    final path = await pickCertFile();
    if (path != null && mounted) {
      setState(() => _clientKeyPath = path);
    }
  }

  Future<void> _save() async {
    if (_showWifi && _isEnterprise) {
      if (!_isTls && _verifyServer && _caPath.isEmpty) {
        showProvisionSnack(context, 'CA certificate file is required');
        return;
      }
      if (_isTls &&
          (_caPath.isEmpty ||
              _clientCertPath.isEmpty ||
              _clientKeyPath.isEmpty)) {
        showProvisionSnack(
          context,
          'CA, client certificate and key files are required',
        );
        return;
      }
    }

    try {
      await runProvisionTask(context, () async {
        final tasks = <Future<bool>>[];

        if (_showWifi) {
          tasks.add(
            writeParam(
              widget.session,
              Mkgw3ParamsKey.wifiSecurityType,
              [_securityType],
            ),
          );
          if (_securityType == 0) {
            tasks.addAll([
              writeString(
                widget.session,
                Mkgw3ParamsKey.wifiSsid,
                _ssidCtrl.text.trim(),
              ),
              writeString(
                widget.session,
                Mkgw3ParamsKey.wifiPassword,
                _wifiPwdCtrl.text,
              ),
            ]);
          } else {
            tasks.add(
              writeString(
                widget.session,
                Mkgw3ParamsKey.wifiSsid,
                _ssidCtrl.text.trim(),
              ),
            );
            if (!_isTls) {
              tasks.addAll([
                widget.session.setWifiEapUsername(_eapUsernameCtrl.text.trim()),
                widget.session.setWifiEapPassword(_eapPwdCtrl.text),
                widget.session.setWifiEapVerifyService(_verifyServer ? 1 : 0),
              ]);
              if (_verifyServer) {
                final caBytes = await readCertFileBytes(_caPath);
                if (caBytes == null) {
                  throw Mkgw3BleException('Failed to read CA certificate file');
                }
                tasks.add(widget.session.setWifiCaBytes(caBytes));
              }
            } else {
              tasks.add(
                widget.session.setWifiEapDomainId(_domainIdCtrl.text.trim()),
              );
              final caBytes = await readCertFileBytes(_caPath);
              final certBytes = await readCertFileBytes(_clientCertPath);
              final keyBytes = await readCertFileBytes(_clientKeyPath);
              if (caBytes == null ||
                  certBytes == null ||
                  keyBytes == null) {
                throw Mkgw3BleException('Failed to read certificate files');
              }
              tasks.addAll([
                widget.session.setWifiCaBytes(caBytes),
                widget.session.setWifiClientCertBytes(certBytes),
                widget.session.setWifiClientKeyBytes(keyBytes),
              ]);
            }
          }
          tasks.add(widget.session.setWifiDhcp(_wifiDhcp ? 1 : 0));
          if (!_wifiDhcp) {
            tasks.add(
              writeParam(
                widget.session,
                Mkgw3ParamsKey.wifiIpInfo,
                encodeIpInfo(
                  IpInfo(
                    ip: _wifiIpCtrl.text.trim(),
                    mask: _wifiMaskCtrl.text.trim(),
                    gateway: _wifiGwCtrl.text.trim(),
                    dns: _wifiDnsCtrl.text.trim(),
                  ),
                ),
              ),
            );
          }
          tasks.add(widget.session.setWifiEapType(_eapType));
        }

        if (_showEth) {
          tasks.add(widget.session.setEthernetDhcp(_ethDhcp ? 1 : 0));
          if (!_ethDhcp) {
            tasks.add(
              writeParam(
                widget.session,
                Mkgw3ParamsKey.ethernetIpInfo,
                encodeIpInfo(
                  IpInfo(
                    ip: _ethIpCtrl.text.trim(),
                    mask: _ethMaskCtrl.text.trim(),
                    gateway: _ethGwCtrl.text.trim(),
                    dns: _ethDnsCtrl.text.trim(),
                  ),
                ),
              ),
            );
          }
        }

        tasks.add(widget.session.setNetworkType(_networkType));
        final results = await Future.wait(tasks);
        if (results.any((ok) => !ok)) {
          throw Mkgw3BleException('Network setup failed');
        }

        if (!mounted) return;
        showProvisionSnack(context, 'Setup succeed!');
        Navigator.of(context).pop({
          'success': true,
          'networkType': _networkType,
        });
      });
    } on Mkgw3BleException catch (e) {
      showProvisionSnack(context, e.message);
    }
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

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Network Settings',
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
                    onTap: () async {
                      final picked = await showBottomPicker(
                        context: context,
                        options: _networkLabels,
                        selectedIndex: _networkType,
                      );
                      if (picked != null) {
                        setState(() => _networkType = picked);
                      }
                    },
                  ),
                ),
                if (_showWifi)
                  SettingsCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'WiFi',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (widget.isFirstConfig)
                              IconButton(
                                tooltip: 'Search WiFi',
                                onPressed: _searchWifi,
                                icon: const Icon(Icons.wifi_find),
                              ),
                          ],
                        ),
                        const SettingsDivider(),
                        SettingsNavRow(
                          title: 'Security',
                          trailing:
                              _securityType == 0 ? 'Personal' : 'Enterprise',
                          onTap: () async {
                            final picked = await showBottomPicker(
                              context: context,
                              options: const ['Personal', 'Enterprise'],
                              selectedIndex: _securityType,
                            );
                            if (picked != null) {
                              setState(() => _securityType = picked);
                            }
                          },
                        ),
                        const SettingsDivider(),
                        SettingsWideTextField(
                          controller: _ssidCtrl,
                          label: 'SSID',
                        ),
                        if (_securityType == 0) ...[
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
                              onChanged: (v) =>
                                  setState(() => _verifyServer = v),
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
                            CertFileSelectRow(
                              label: 'CA Certificate',
                              fileName: fileNameOf(_caPath),
                              onSelect: _pickCaFile,
                            ),
                          ],
                          if (_isTls) ...[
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
                      ],
                    ),
                  ),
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
