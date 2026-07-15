import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_msg_id.dart';
import '../../theme/device_detail_theme.dart';
import '../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import 'data_parsing_page.dart';
import 'detail_mqtt_common.dart';
import 'filter_adv_name_page.dart';
import 'filter_duplicate_page.dart';
import 'filter_mac_page.dart';
import 'filter_raw_data_page.dart';
import 'upload_interval_page.dart';
import 'upload_option_page.dart';

/// Remote scanner filter & upload hub — mirrors Android [ScannerUploadOptionKgw3Activity].
class ScannerUploadOptionPage extends StatefulWidget {
  const ScannerUploadOptionPage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<ScannerUploadOptionPage> createState() =>
      _ScannerUploadOptionPageState();
}

class _ScannerUploadOptionPageState extends State<ScannerUploadOptionPage>
    with MqttDetailPageMixin<ScannerUploadOptionPage> {
  @override
  GatewayDevice get device => widget.device;

  double _rssiProgress = 0;
  int _relationshipSelected = 0;
  int _phySelected = 0;
  int _duplicateSelected = 0;
  int _scanModeSelected = 0;
  bool _loading = true;

  List<String> get _relationshipOptions => device.isV2
      ? relationshipOptions
      : relationshipOptions.take(8).toList();

  List<String> get _phyOptions => device.isV2 ? phyOptionsV2 : phyOptionsV1;

  int get _rssiDbm => _rssiProgress.round() - 127;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final rssiData =
          await api.read(device, MqttMsgId.READ_MSG_ID_FILTER_RSSI);
      if (!mounted) return;
      final rssi = readInt(rssiData?['rssi'], defaultValue: -127);
      _rssiProgress = (rssi + 127).toDouble().clamp(0, 127);

      final relData = await api.read(
        device,
        MqttMsgId.READ_MSG_ID_FILTER_RELATIONSHIP,
      );
      if (!mounted) return;
      _relationshipSelected =
          readInt(relData?['relation']).clamp(0, _relationshipOptions.length - 1);

      final phyData =
          await api.read(device, MqttMsgId.READ_MSG_ID_FILTER_PHY);
      if (!mounted) return;
      _phySelected =
          readInt(phyData?['phy_filter']).clamp(0, _phyOptions.length - 1);

      if (device.isV2) {
        final dupData = await api.read(
          device,
          MqttMsgId.READ_MSG_ID_DUPLICATE_DATA_FILTER,
        );
        if (!mounted) return;
        _duplicateSelected = readInt(dupData?['rule'])
            .clamp(0, duplicateFilterOptions.length - 1);

        final scanData =
            await api.read(device, MqttMsgId.READ_MSG_ID_SCAN_MODE);
        if (!mounted) return;
        _scanModeSelected =
            readInt(scanData?['scan_mode']).clamp(0, scanModeOptions.length - 1);
      }

      setState(() => _loading = false);
    }, onTimeout: () => setState(() => _loading = false));
  }

  Future<void> _save() async {
    await saveWithFeedback(() async {
      if (!await api.config(device, MqttMsgId.CONFIG_MSG_ID_FILTER_RSSI, {
        'rssi': _rssiDbm,
      })) {
        return false;
      }
      if (!await api.config(
        device,
        MqttMsgId.CONFIG_MSG_ID_FILTER_RELATIONSHIP,
        {'relation': _relationshipSelected},
      )) {
        return false;
      }
      if (!await api.config(device, MqttMsgId.CONFIG_MSG_ID_FILTER_PHY, {
        'phy_filter': _phySelected,
      })) {
        return false;
      }
      if (device.isV2) {
        if (!await api.config(
          device,
          MqttMsgId.CONFIG_MSG_ID_DUPLICATE_DATA_FILTER,
          {'rule': _duplicateSelected},
        )) {
          return false;
        }
        return api.config(device, MqttMsgId.CONFIG_MSG_ID_SCAN_MODE, {
          'scan_mode': _scanModeSelected,
        });
      }
      return true;
    });
  }

  Future<void> _pickRelationship() async {
    final picked = await showBottomPicker(
      context: context,
      options: _relationshipOptions,
      selectedIndex: _relationshipSelected,
    );
    if (picked != null) {
      setState(() => _relationshipSelected = picked);
    }
  }

  Future<void> _pickPhy() async {
    final picked = await showBottomPicker(
      context: context,
      options: _phyOptions,
      selectedIndex: _phySelected,
    );
    if (picked != null) {
      setState(() => _phySelected = picked);
    }
  }

  Future<void> _pickDuplicate() async {
    final picked = await showBottomPicker(
      context: context,
      options: duplicateFilterOptions,
      selectedIndex: _duplicateSelected,
    );
    if (picked != null) {
      setState(() => _duplicateSelected = picked);
    }
  }

  Future<void> _pickScanMode() async {
    final picked = await showBottomPicker(
      context: context,
      options: scanModeOptions,
      selectedIndex: _scanModeSelected,
    );
    if (picked != null) {
      setState(() => _scanModeSelected = picked);
    }
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: device.name.isNotEmpty ? device.name : device.mac,
      showSave: !_loading,
      onSave: _save,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                // Filter by RSSI
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Text(
                            'Filter by RSSI',
                            style: TextStyle(
                              fontSize: 15,
                              color: DeviceDetailTheme.textPrimary,
                            ),
                          ),
                          SizedBox(width: 15),
                          Text(
                            '(-127dBm~0dBm)',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFFB3B3B3),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Slider(
                              value: _rssiProgress.clamp(0, 127),
                              min: 0,
                              max: 127,
                              activeColor: DeviceDetailTheme.primary,
                              onChanged: (v) =>
                                  setState(() => _rssiProgress = v),
                            ),
                          ),
                          SizedBox(
                            width: 70,
                            child: Text(
                              '${_rssiDbm}dBm',
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 15,
                                color: DeviceDetailTheme.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Only devices with RSSI ≥ ${_rssiDbm}dBm will be uploaded',
                        style: const TextStyle(
                          fontSize: 12,
                          color: DeviceDetailTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                // Filter by PHY
                _ScannerWhiteRow(
                  label: 'Filter by PHY',
                  child: BlueValueButton(
                    text: _phyOptions[_phySelected],
                    minWidth: 115,
                    onTap: _pickPhy,
                  ),
                ),
                _ScannerNavRow(
                  title: 'Filter by MAC address',
                  onTap: () => _open(FilterMacPage(device: device)),
                ),
                _ScannerNavRow(
                  title: 'Filter by ADV Name',
                  onTap: () => _open(FilterAdvNamePage(device: device)),
                ),
                _ScannerNavRow(
                  title: 'Filter by Raw Data',
                  onTap: () => _open(FilterRawDataPage(device: device)),
                ),
                // Filter Logic
                _ScannerWhiteRow(
                  label: 'Filter Logic',
                  child: BlueValueButton(
                    text: _relationshipOptions[_relationshipSelected],
                    minWidth: 150,
                    onTap: _pickRelationship,
                  ),
                ),
                // Duplicate Data Filter — V2 inline, V1 nav
                if (device.isV2)
                  _ScannerWhiteRow(
                    label: 'Duplicate Data Filter',
                    child: BlueValueButton(
                      text: duplicateFilterOptions[_duplicateSelected],
                      minWidth: 150,
                      onTap: _pickDuplicate,
                    ),
                  )
                else
                  _ScannerNavRow(
                    title: 'Duplicate Data Filter',
                    onTap: () => _open(FilterDuplicatePage(device: device)),
                  ),
                if (device.isV2)
                  _ScannerWhiteRow(
                    label: 'Scan Mode',
                    child: BlueValueButton(
                      text: scanModeOptions[_scanModeSelected],
                      minWidth: 150,
                      onTap: _pickScanMode,
                    ),
                  ),
                const SizedBox(height: 12),
                _ScannerNavRow(
                  title: 'Upload Data Option',
                  onTap: () => _open(UploadOptionPage(device: device)),
                ),
                if (device.isV2) ...[
                  _ScannerNavRow(
                    title: 'Upload Data Interval',
                    onTap: () => _open(UploadIntervalPage(device: device)),
                  ),
                  _ScannerNavRow(
                    title: 'Data parsing setting',
                    onTap: () => _open(DataParsingPage(device: device)),
                  ),
                ],
                const SizedBox(height: 20),
              ],
            ),
    );
  }
}

class _ScannerNavRow extends StatelessWidget {
  const _ScannerNavRow({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 50,
          margin: const EdgeInsets.only(top: 1),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    color: DeviceDetailTheme.textPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: DeviceDetailTheme.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannerWhiteRow extends StatelessWidget {
  const _ScannerWhiteRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: Container(
        margin: const EdgeInsets.only(top: 1),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        constraints: const BoxConstraints(minHeight: 50),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  color: DeviceDetailTheme.textPrimary,
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}
