import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/gateway_device.dart';
import '../../services/app_controller.dart';
import '../theme/app_theme.dart';
import '../theme/device_detail_theme.dart';
import '../widgets/common_confirm_dialog.dart';
import '../widgets/device_item.dart';
import 'about_page.dart';
import 'add/device_scanner_page.dart';
import 'app_mqtt_settings_page.dart';
import 'detail/device_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final AppController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AppController.instance;
  }

  bool get _mqttConnected => _controller.mqttService.isConnected;

  Future<void> _openMqttSettings() async {
    await Navigator.of(context).push(
      AppTheme.slidePageRoute(const AppMqttSettingsPage()),
    );
  }

  void _openAbout() {
    Navigator.of(context).push(
      AppTheme.slidePageRoute(const AboutPage()),
    );
  }

  void _onAddDevice() {
    Navigator.of(context).push(
      AppTheme.slidePageRoute(const DeviceScannerPage()),
    );
  }

  void _onDeviceTap(GatewayDevice device) {
    if (!_mqttConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('MQTT is not connected')),
      );
      return;
    }
    if (!device.isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Device is offline')),
      );
      return;
    }
    Navigator.of(context).push(
      AppTheme.slidePageRoute(DeviceDetailPage(device: device)),
    );
  }

  Future<void> _confirmRemoveDevice(GatewayDevice device) async {
    final confirmed = await showCommonConfirmDialog(
      context: context,
      title: 'Remove Device',
      message: 'Please confirm again whether to \n remove the device',
      confirmText: 'Confirm',
      actionColor: AppTheme.titleBarColor,
    );
    if (!confirmed || !mounted) return;

    if (!_mqttConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('MQTT is not connected')),
      );
      return;
    }

    await _controller.removeDevice(device.mac);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DeviceDetailTheme.background,
      appBar: AppBar(
        toolbarHeight: 55,
        backgroundColor: AppTheme.titleBarColor,
        centerTitle: true,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: AppTheme.titleBarColor,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        title: const Text(
          'MKGW3Flutter',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'APP MQTT settings',
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: _openMqttSettings,
          ),
          IconButton(
            tooltip: 'Add device',
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: _onAddDevice,
          ),
          IconButton(
            tooltip: 'About',
            icon: Image.asset(
              'assets/images/ic_about.png',
              width: 22,
              height: 22,
            ),
            onPressed: _openAbout,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final devices = _controller.devices;
          return Column(
            children: [
              if (!_mqttConnected) _MqttDisconnectedBanner(onTap: _openMqttSettings),
              Expanded(
                child: devices.isEmpty
                    ? const _EmptyDeviceState()
                    : ListView.builder(
                        itemCount: devices.length,
                        itemBuilder: (context, index) {
                          final device = devices[index];
                          return Dismissible(
                            key: ValueKey(device.mac),
                            direction: DismissDirection.endToStart,
                            background: const ColoredBox(
                              color: Color(0xFFE53935),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Padding(
                                  padding: EdgeInsets.only(right: 20),
                                  child: Icon(Icons.delete, color: Colors.white),
                                ),
                              ),
                            ),
                            confirmDismiss: (_) => showCommonConfirmDialog(
                              context: context,
                              title: 'Remove Device',
                              message:
                                  'Please confirm again whether to \n remove the device',
                              confirmText: 'Confirm',
                              actionColor: AppTheme.titleBarColor,
                            ),
                            onDismissed: (_) {
                              if (_mqttConnected) {
                                _controller.removeDevice(device.mac);
                              }
                            },
                            child: GatewayDeviceListTile(
                              device: device,
                              onTap: () => _onDeviceTap(device),
                              onLongPress: () => _confirmRemoveDevice(device),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MqttDisconnectedBanner extends StatelessWidget {
  const _MqttDisconnectedBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFF3E0),
      child: InkWell(
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(Icons.cloud_off, color: Color(0xFFE65100), size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'MQTT disconnected. Tap to open APP MQTT settings.',
                  style: TextStyle(
                    color: Color(0xFFE65100),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, color: Color(0xFFE65100)),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyDeviceState extends StatelessWidget {
  const _EmptyDeviceState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'No devices. Configure APP MQTT and add a gateway.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            color: Color(0xFF808080),
          ),
        ),
      ),
    );
  }
}
