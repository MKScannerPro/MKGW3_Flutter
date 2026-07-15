import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../models/gateway_device.dart';
import '../../../../mqtt/mqtt_device_api.dart';
import '../../../../mqtt/mqtt_message.dart';
import '../../../../mqtt/mqtt_msg_id.dart';
import '../../../../services/app_controller.dart';
import '../../../widgets/device_detail/settings_widgets.dart';
import '../detail_mqtt_common.dart';
import 'beacon_connect.dart';
import 'beacon_dfu_page.dart';
import 'beacon_navigation.dart';
import 'beacon_product_config.dart';
import 'beacon_types.dart';

Future<MqttIncomingMessage?> beaconNotifyRequest({
  required GatewayDevice device,
  required MqttDeviceApi api,
  required int configMsgId,
  required int notifyMsgId,
  Map<String, dynamic> data = const {},
}) async {
  // Reads must wait for NOTIFY only — CONFIG echo often has empty data and
  // would wipe product_model / firmware if accepted first.
  final wait = api.waitFor(device, notifyMsgId);
  await AppController.instance.publishToDevice(device, configMsgId, data);
  return wait;
}

Future<bool> beaconNotifyConfig({
  required GatewayDevice device,
  required MqttDeviceApi api,
  required int configMsgId,
  required int notifyMsgId,
  Map<String, dynamic> data = const {},
}) async {
  // Writes may reply with CONFIG echo (same msg_id) or NOTIFY.
  final wait = api.waitForAny(device, {configMsgId, notifyMsgId});
  await AppController.instance.publishToDevice(device, configMsgId, data);
  final response = await wait;
  if (response == null) {
    throw StateError('Set up failed');
  }
  if (!response.isSuccess) {
    final msg = response.resultMsg?.trim();
    throw StateError(
      (msg != null && msg.isNotEmpty) ? msg : 'Set up failed',
    );
  }
  return true;
}

Widget beaconInfoRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        Expanded(
          flex: 3,
          child: Text(value, textAlign: TextAlign.end),
        ),
      ],
    ),
  );
}

Widget beaconCountClearRow({
  required String label,
  required String value,
  required VoidCallback onClear,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        Text(value),
        const SizedBox(width: 8),
        BlueValueButton(text: 'Clear', onTap: onClear, minWidth: 56),
      ],
    ),
  );
}

Widget beaconInfoCard(
  BeaconInfo info, {
  List<Widget> extraRows = const [],
  bool showBattery = true,
}) {
  return SettingsCard(
    child: Column(
      children: [
        beaconInfoRow('MAC', info.mac.toUpperCase()),
        if (info.productModel.isNotEmpty)
          beaconInfoRow('Product model', info.productModel),
        if (info.companyName.isNotEmpty)
          beaconInfoRow('Manufacturer', info.companyName),
        if (info.firmwareVersion.isNotEmpty)
          beaconInfoRow('Firmware', info.firmwareVersion),
        if (info.hardwareVersion.isNotEmpty)
          beaconInfoRow('Hardware', info.hardwareVersion),
        if (info.softwareVersion.isNotEmpty)
          beaconInfoRow('Software', info.softwareVersion),
        if (showBattery && info.batteryMv > 0)
          beaconInfoRow('Battery', '${info.batteryMv} mV'),
        ...extraRows,
      ],
    ),
  );
}

Widget beaconNavCard(List<Widget> children) {
  final rows = <Widget>[];
  for (var i = 0; i < children.length; i++) {
    rows.add(children[i]);
    if (i < children.length - 1) {
      rows.add(const SettingsDivider());
    }
  }
  return SettingsCard(child: Column(children: rows));
}

Widget beaconActionsCard({
  VoidCallback? onDisconnect,
  VoidCallback? onPowerOff,
  required VoidCallback onDfu,
}) {
  return SettingsCard(
    child: Column(
      children: [
        if (onDisconnect != null) ...[
          BlueValueButton(text: 'Disconnect', onTap: onDisconnect),
          const SizedBox(height: 8),
        ],
        if (onPowerOff != null) ...[
          BlueValueButton(text: 'Power Off', onTap: onPowerOff),
          const SizedBox(height: 8),
        ],
        BlueValueButton(text: 'DFU', onTap: onDfu),
      ],
    ),
  );
}

Future<bool> confirmPowerOff(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Warning!'),
      content: const Text(
        'Are you sure to turn off the Beacon? Please make sure the Beacon has a button to turn on!',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('OK'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

mixin BeaconPageMixin<T extends StatefulWidget> on State<T>, MqttDetailPageMixin<T> {
  StreamSubscription<MqttIncomingMessage>? _bleDisconnectSub;
  bool _disconnectHandled = false;

  /// Listen for unsolicited 1200/3210 disconnect, matching Android beacon pages.
  void initBeaconDisconnectListener() {
    _bleDisconnectSub = controller.mqttMessages.listen(_onBleDisconnectMessage);
  }

  void disposeBeaconDisconnectListener() {
    _bleDisconnectSub?.cancel();
  }

  void _onBleDisconnectMessage(MqttIncomingMessage message) {
    if (_disconnectHandled) return;
    if (message.mac.toLowerCase() != device.mac.toLowerCase()) return;
    final id = message.msgId;
    if (id != MqttMsgId.CONFIG_MSG_ID_BLE_DISCONNECT &&
        id != MqttMsgId.NOTIFY_MSG_ID_BLE_DISCONNECT) {
      return;
    }
    if (!message.isSuccess || !mounted) return;
    _finishDisconnectNavigation(showFeedback: false);
  }

  void _finishDisconnectNavigation({required bool showFeedback}) {
    if (_disconnectHandled || !mounted) return;
    _disconnectHandled = true;
    if (showFeedback) {
      showDetailSnack(context, 'Bluetooth disconnect');
    }
    popToGatewayDetail(context, device);
  }

  Future<void> disconnectBeaconMac(
    String beaconMac, {
    bool popToGateway = true,
  }) async {
    if (!await confirmBeaconDisconnect(context)) return;
    final ok = await saveWithFeedback(
      () => disconnectBeacon(device: device, api: api, beaconMac: beaconMac),
      successMessage: 'Bluetooth disconnect',
      failureMessage: 'Set up failed',
    );
    if (!ok || !mounted || !popToGateway) return;
    _finishDisconnectNavigation(showFeedback: false);
  }

  void backToGatewayDetail() => popToGatewayDetail(context, device);

  void openDfu(String beaconMac, {required int beaconType}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BeaconDfuPage(
          device: device,
          beaconMac: beaconMac,
          beaconType: beaconType,
        ),
      ),
    );
  }

  Future<void> powerOffBeacon({
    required BeaconProductType type,
    required String beaconMac,
    bool popOnSuccess = true,
  }) async {
    if (!await confirmPowerOff(context)) return;
    final ok = await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: type.powerOffMsgId,
        notifyMsgId: type.powerOffNotify,
        data: {'mac': beaconMac},
      ),
      successMessage: 'Setup succeed',
      failureMessage: 'Setup failed',
    );
    if (ok && popOnSuccess && mounted) {
      popToGatewayDetail(context, device);
    }
  }

  Future<void> refreshBeaconStatus({
    required BeaconProductType type,
    required String beaconMac,
    required BeaconInfo current,
    required void Function(BeaconInfo info) onUpdated,
  }) async {
    final statusConfig = type.statusConfig;
    final statusNotify = type.statusNotify;
    if (statusConfig == null || statusNotify == null) return;
    final response = await runMqttTask(
      context,
      () => beaconNotifyRequest(
        device: device,
        api: api,
        configMsgId: statusConfig,
        notifyMsgId: statusNotify,
        data: {'mac': beaconMac},
      ),
    );
    if (!mounted) return;
    if (response == null || !response.isSuccess) {
      showDetailSnack(context, 'Setup failed');
      return;
    }
    showDetailSnack(context, 'Setup succeed!');
    onUpdated(current.mergeStatus(response.data));
  }
}
