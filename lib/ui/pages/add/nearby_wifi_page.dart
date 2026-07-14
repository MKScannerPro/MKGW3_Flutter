import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mkgw3_flutter/ble/mkgw3.dart';

import '../../theme/app_theme.dart';
import '../../widgets/ble_loading_overlay.dart';
import 'ble_param_utils.dart';
import 'provision_common.dart';

class NearbyWifiPage extends StatefulWidget {
  const NearbyWifiPage({super.key, required this.session});

  final Mkgw3DeviceSession session;

  @override
  State<NearbyWifiPage> createState() => _NearbyWifiPageState();
}

class _NearbyWifiPageState extends State<NearbyWifiPage>
    with ProvisionDisconnectMixin<NearbyWifiPage> {
  final List<NearbyWifiInfo> _wifiList = [];
  StreamSubscription<Mkgw3ParamResult>? _wifiSub;
  bool _searching = false;

  @override
  Mkgw3DeviceSession get provisionSession => widget.session;

  @override
  void initState() {
    super.initState();
    _wifiSub = widget.session.client.wifiSearchResultEvents.listen(_onWifiResult);
    WidgetsBinding.instance.addPostFrameCallback((_) => _search());
  }

  @override
  void dispose() {
    _wifiSub?.cancel();
    super.dispose();
  }

  void _onWifiResult(Mkgw3ParamResult result) {
    final parsed = parseWifiSearchResult(result.data);
    if (parsed.isEmpty) return;
    setState(() {
      for (final item in parsed) {
        final exists = _wifiList.any((w) => w.ssid == item.ssid);
        if (!exists) {
          _wifiList.add(item);
        }
      }
      _searching = false;
    });
  }

  Future<void> _search() async {
    setState(() {
      _searching = true;
      _wifiList.clear();
    });
    try {
      await runWithBleLoading(context, () async {
        final ok = await widget.session.startWifiSearch();
        if (!ok) {
          throw Mkgw3BleException('WiFi search failed');
        }
        await Future<void>.delayed(const Duration(seconds: 3));
      });
    } on Mkgw3BleException catch (e) {
      showProvisionSnack(context, e.message);
      setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.titleBarColor,
      appBar: AppBar(
        title: const Text('Nearby WiFi'),
        actions: [
          IconButton(
            onPressed: _searching ? null : _search,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ColoredBox(
        color: const Color(0xFFF2F2F2),
        child: _wifiList.isEmpty
            ? Center(
                child: Text(
                  _searching ? 'Searching...' : 'No WiFi networks found',
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: _wifiList.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final wifi = _wifiList[index];
                  return Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    child: ListTile(
                      title: Text(wifi.ssid),
                      subtitle: Text('${wifi.bssid}  ${wifi.rssi} dBm'),
                      onTap: () => Navigator.of(context).pop(wifi.ssid),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
