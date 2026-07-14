import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import 'data_parsing_page.dart';
import 'data_report_timeout_page.dart';
import 'filter_adv_name_page.dart';
import 'filter_duplicate_page.dart';
import 'filter_ibeacon_page.dart';
import 'filter_mac_page.dart';
import 'filter_nano_page.dart';
import 'filter_other_page.dart';
import 'filter_phy_page.dart';
import 'filter_pir_page.dart';
import 'filter_relationship_page.dart';
import 'filter_rssi_page.dart';
import 'filter_tof_page.dart';
import 'filter_uid_page.dart';
import 'filter_url_page.dart';
import 'filter_tlm_page.dart';
import 'filter_bxp_page.dart';
import 'scan_mode_page.dart';
import 'upload_interval_page.dart';
import 'upload_option_page.dart';

class ScannerUploadOptionPage extends StatelessWidget {
  const ScannerUploadOptionPage({super.key, required this.device});

  final GatewayDevice device;

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Scanner & Upload',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: Column(
              children: [
                SettingsNavRow(
                  title: 'RSSI Filter',
                  onTap: () => _open(context, FilterRssiPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'Filter Relationship',
                  onTap: () =>
                      _open(context, FilterRelationshipPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'MAC Filter',
                  onTap: () => _open(context, FilterMacPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'ADV Name Filter',
                  onTap: () =>
                      _open(context, FilterAdvNamePage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'PHY Filter',
                  onTap: () => _open(context, FilterPhyPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'Upload Data Option',
                  onTap: () =>
                      _open(context, UploadOptionPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'Duplicate Data Filter',
                  onTap: () =>
                      _open(context, FilterDuplicatePage(device: device)),
                ),
              ],
            ),
          ),
          SettingsCard(
            child: Column(
              children: [
                SettingsNavRow(
                  title: 'iBeacon Filter',
                  onTap: () =>
                      _open(context, FilterIBeaconPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'UID Filter',
                  onTap: () => _open(context, FilterUidPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'URL Filter',
                  onTap: () => _open(context, FilterUrlPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'TLM Filter',
                  onTap: () => _open(context, FilterTlmPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'BXP Filter',
                  onTap: () => _open(context, FilterBxpPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'PIR Filter',
                  onTap: () => _open(context, FilterPirPage(device: device)),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'Other Filter',
                  onTap: () => _open(context, FilterOtherPage(device: device)),
                ),
                if (device.isV2) ...[
                  const SettingsDivider(),
                  SettingsNavRow(
                    title: 'TOF Filter',
                    onTap: () => _open(context, FilterTofPage(device: device)),
                  ),
                  const SettingsDivider(),
                  SettingsNavRow(
                    title: 'Nano Filter',
                    onTap: () =>
                        _open(context, FilterNanoPage(device: device)),
                  ),
                ],
              ],
            ),
          ),
          if (device.isV2)
            SettingsCard(
              child: Column(
                children: [
                  SettingsNavRow(
                    title: 'Scan Mode',
                    onTap: () => _open(context, ScanModePage(device: device)),
                  ),
                  const SettingsDivider(),
                  SettingsNavRow(
                    title: 'Data Parsing',
                    onTap: () =>
                        _open(context, DataParsingPage(device: device)),
                  ),
                  const SettingsDivider(),
                  SettingsNavRow(
                    title: 'Upload Interval',
                    onTap: () =>
                        _open(context, UploadIntervalPage(device: device)),
                  ),
                ],
              ),
            )
          else
            SettingsCard(
              child: SettingsNavRow(
                title: 'Data Report Timeout',
                onTap: () =>
                    _open(context, DataReportTimeoutPage(device: device)),
              ),
            ),
        ],
      ),
    );
  }
}
