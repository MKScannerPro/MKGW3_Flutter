import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mkgw3_flutter/ble/mkgw3.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../services/app_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ble_loading_overlay.dart';
import '../../widgets/ble_password_dialog.dart';
import 'ble_param_utils.dart';
import 'device_config_page.dart';
import 'provision_common.dart';

class DeviceScannerPage extends StatefulWidget {
  const DeviceScannerPage({super.key, this.nameFilter = ''});

  final String nameFilter;

  @override
  State<DeviceScannerPage> createState() => _DeviceScannerPageState();
}

class _DeviceScannerPageState extends State<DeviceScannerPage>
    with SingleTickerProviderStateMixin {
  final Map<String, Mkgw3DeviceInfo> _devices = {};
  StreamSubscription<List<ScanResult>>? _scanSub;
  Timer? _scanTimer;
  bool _scanning = false;
  late final AnimationController _refreshController;
  String _filter = '';

  @override
  void initState() {
    super.initState();
    _filter = widget.nameFilter;
    _refreshController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    unawaited(_startScan());
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    _scanSub?.cancel();
    _refreshController.dispose();
    unawaited(FlutterBluePlus.stopScan());
    super.dispose();
  }

  Future<bool> _ensurePermissions() async {
    if (Platform.isAndroid) {
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse,
      ].request();
      if (statuses.values.any((s) => s.isDenied || s.isPermanentlyDenied)) {
        return false;
      }
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        showProvisionSnack(
          context,
          'Location service is required for BLE scan on Android',
        );
        return false;
      }
    } else if (Platform.isIOS) {
      final status = await Permission.bluetooth.request();
      if (status.isDenied || status.isPermanentlyDenied) {
        return false;
      }
    }
    return true;
  }

  Future<void> _startScan() async {
    if (_scanning) {
      return;
    }
    final granted = await _ensurePermissions();
    if (!granted) {
      showProvisionSnack(context, 'Bluetooth permissions are required');
      return;
    }

    if (await FlutterBluePlus.isSupported == false) {
      showProvisionSnack(context, 'BLE is not supported on this device');
      return;
    }

    final adapterState = await FlutterBluePlus.adapterState.first;
    if (adapterState != BluetoothAdapterState.on) {
      if (Platform.isAndroid) {
        try {
          await FlutterBluePlus.turnOn();
        } catch (_) {
          showProvisionSnack(context, 'Please enable Bluetooth');
          return;
        }
      } else {
        showProvisionSnack(context, 'Please enable Bluetooth');
        return;
      }
    }

    setState(() {
      _devices.clear();
      _scanning = true;
    });
    _refreshController.repeat();

    await FlutterBluePlus.stopScan();
    _scanSub?.cancel();
    _scanSub = FlutterBluePlus.scanResults.listen(_onScanResults);
    await FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 60),
      androidUsesFineLocation: true,
    );

    _scanTimer?.cancel();
    _scanTimer = Timer(const Duration(seconds: 60), _stopScan);
  }

  void _onScanResults(List<ScanResult> results) {
    final filter = _filter.trim().toLowerCase();
    for (final result in results) {
      final mac = result.device.remoteId.str;
      final info = Mkgw3DeviceInfo.fromScanResult(
        scanResult: result,
        mac: mac,
      );
      if (info == null) {
        continue;
      }
      if (filter.isNotEmpty &&
          !info.name.toLowerCase().contains(filter) &&
          !mac.toLowerCase().contains(filter)) {
        continue;
      }
      _devices[mac] = info;
    }
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _stopScan() async {
    _scanTimer?.cancel();
    _scanTimer = null;
    await FlutterBluePlus.stopScan();
    await _scanSub?.cancel();
    _scanSub = null;
    if (!mounted) return;
    setState(() => _scanning = false);
    _refreshController.stop();
    _refreshController.reset();
  }

  Future<void> _refreshScan() async {
    await _stopScan();
    await _startScan();
  }

  Future<void> _onDeviceTap(Mkgw3DeviceInfo info) async {
    await _stopScan();

    final saved = AppController.instance.getDevicePassword();
    final password = await showBlePasswordDialog(
      context: context,
      initialPassword: saved.isNotEmpty ? saved : defaultBlePassword,
    );
    if (!mounted || password == null) {
      await _startScan();
      return;
    }

    try {
      await runWithBleLoading(context, () async {
        final session = await Mkgw3DeviceSession.connect(
          deviceInfo: info,
          password: password,
        );
        await AppController.instance.saveDevicePassword(password);
        if (!mounted) return;
        await Navigator.of(context).push(
          AppTheme.slidePageRoute(
            DeviceConfigPage(
              session: session,
              isFirstConfig: info.isFirstConfig,
              deviceType: info.deviceType,
            ),
          ),
        );
      });
    } on Mkgw3BleException catch (e) {
      if (mounted) {
        showProvisionSnack(context, e.message);
      }
    } catch (_) {
      if (mounted) {
        showProvisionSnack(context, 'Connection failed, please try again');
      }
    } finally {
      await Mkgw3DeviceSession.active?.disconnect();
      if (mounted) {
        await _startScan();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final devices = _devices.values.toList()
      ..sort((a, b) => b.rssi.compareTo(a.rssi));

    return Scaffold(
      backgroundColor: AppTheme.titleBarColor,
      appBar: AppBar(
        title: const Text('Scan Devices'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refreshScan,
            icon: RotationTransition(
              turns: _refreshController,
              child: const Icon(Icons.refresh),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Filter by name or MAC (optional)',
                filled: true,
                fillColor: Colors.white,
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) => setState(() => _filter = value),
            ),
          ),
          Expanded(
            child: ColoredBox(
              color: const Color(0xFFF2F2F2),
              child: devices.isEmpty
                  ? Center(
                      child: Text(
                        _scanning ? 'Scanning...' : 'No devices found',
                        style: const TextStyle(color: Color(0xFF666666)),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: devices.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final device = devices[index];
                        return _ScannerDeviceTile(
                          device: device,
                          onTap: () => _onDeviceTap(device),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerDeviceTile extends StatelessWidget {
  const _ScannerDeviceTile({
    required this.device,
    required this.onTap,
  });

  final Mkgw3DeviceInfo device;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = device.name.isNotEmpty ? device.name : device.mac;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text('${device.rssi} dBm'),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                device.mac,
                style: const TextStyle(color: Color(0xFF666666)),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _Badge(
                    label: device.deviceType == 1 ? 'V2' : 'V1',
                    color: AppTheme.titleBarColor,
                  ),
                  if (device.isFirstConfig)
                    const _Badge(
                      label: 'First-config',
                      color: Color(0xFF4CAF50),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
