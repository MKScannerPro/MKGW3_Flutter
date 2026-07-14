import 'package:flutter/material.dart';
import 'package:mkgw3_flutter/ble/mkgw3.dart';
import 'package:mkgw3_flutter/ble/mkgw3_params_key.dart';

import '../../widgets/device_detail/settings_widgets.dart';
import 'ble_param_utils.dart';
import 'provision_common.dart';

class DeviceInfoBlePage extends StatefulWidget {
  const DeviceInfoBlePage({
    super.key,
    required this.session,
    required this.deviceType,
  });

  final Mkgw3DeviceSession session;
  final int deviceType;

  @override
  State<DeviceInfoBlePage> createState() => _DeviceInfoBlePageState();
}

class _DeviceInfoBlePageState extends State<DeviceInfoBlePage>
    with ProvisionDisconnectMixin<DeviceInfoBlePage> {
  final Map<String, String> _fields = {};
  bool _loading = true;

  @override
  Mkgw3DeviceSession get provisionSession => widget.session;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      await runProvisionTask(context, () async {
        _fields['Device Name'] = readString(
          await widget.session.readDeviceName(),
        );
        _fields['Product Model'] = await widget.session.readModelNumber();
        _fields['Manufacturer'] = await widget.session.readManufacturerName();
        _fields['WiFi Firmware'] = await widget.session.readFirmwareRevision();
        _fields['Hardware Version'] = await widget.session.readHardwareRevision();
        _fields['Software Version'] = await widget.session.readSoftwareRevision();
        if (widget.deviceType != 0) {
          _fields['BLE Firmware'] = readString(
            await readParam(widget.session, Mkgw3ParamsKey.bleFirmwareVersion),
          );
        }
        _fields['WiFi MAC'] = bytesToMac(
          (await widget.session.readWifiMac()).data,
        );
        _fields['Ethernet MAC'] = bytesToMac(
          (await widget.session.readEthernetMac()).data,
        );
        _fields['BLE MAC'] = bytesToMac(
          (await widget.session.readBleMac()).data,
        );
        if (mounted) setState(() => _loading = false);
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Device Info',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                SettingsCard(
                  child: Column(
                    children: _fields.entries.map((entry) {
                      final isLast = entry == _fields.entries.last;
                      return Column(
                        children: [
                          SettingsLabelRow(
                            label: entry.key,
                            child: Text(
                              entry.value.isEmpty ? 'N/A' : entry.value,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (!isLast) const SettingsDivider(),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
    );
  }
}
