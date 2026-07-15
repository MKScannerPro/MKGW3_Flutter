import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../models/gateway_device.dart';
import '../../../../mqtt/mqtt_device_api.dart';
import '../../../../mqtt/mqtt_message.dart';
import '../../../../mqtt/mqtt_msg_id.dart';
import '../../../../services/app_controller.dart';
import 'beacon_hub_page.dart';
import 'beacon_navigation.dart';
import 'beacon_types.dart';
import 'other_info_page.dart';

Future<void> connectBeacon({
  required BuildContext context,
  required GatewayDevice device,
  required MqttDeviceApi api,
  required BeaconProductType type,
  required String beaconMac,
  String? password,
  bool replaceCurrentRoute = false,
}) async {
  // Android always sends mac; non-Other types also send passwd.
  final data = <String, dynamic>{'mac': beaconMac};
  if (type != BeaconProductType.other) {
    data['passwd'] = password ?? '';
  }

  final waitFuture = api.waitFor(
    device,
    type.connectResultMsgId,
    timeout: const Duration(seconds: 50),
  );
  await AppController.instance.publishToDevice(device, type.connectMsgId, data);
  final response = await waitFuture;
  if (response == null) {
    throw StateError('Connect timed out');
  }

  final result = Map<String, dynamic>.from(response.data);
  final resultCode = readInt(result['result_code'], defaultValue: -1);
  if (resultCode != 0) {
    final msg = result['result_msg']?.toString() ?? 'Connect failed';
    throw StateError(msg);
  }

  if (!context.mounted) return;

  final beaconInfo = BeaconInfo.fromData(result);

  if (type == BeaconProductType.other) {
    final info = OtherDeviceInfo.fromData(result);
    pushGatewayBeaconPage(
      context,
      device,
      OtherInfoPage(device: device, otherInfo: info),
      replaceCurrentRoute: replaceCurrentRoute,
    );
    return;
  }

  pushGatewayBeaconPage(
    context,
    device,
    BeaconProductPage(
      device: device,
      beaconInfo: beaconInfo,
      productType: type,
    ),
    replaceCurrentRoute: replaceCurrentRoute,
  );
}

Future<bool> disconnectBeacon({
  required GatewayDevice device,
  required MqttDeviceApi api,
  required String beaconMac,
}) async {
  // Android accepts CONFIG 1200 echo or NOTIFY 3210 as disconnect result.
  final wait = api.waitForAny(device, {
    MqttMsgId.CONFIG_MSG_ID_BLE_DISCONNECT,
    MqttMsgId.NOTIFY_MSG_ID_BLE_DISCONNECT,
  });
  await AppController.instance.publishToDevice(
    device,
    MqttMsgId.CONFIG_MSG_ID_BLE_DISCONNECT,
    {'mac': beaconMac},
  );
  final response = await wait;
  return response?.isSuccess ?? false;
}

Future<MqttIncomingMessage?> requestOtherInfo({
  required GatewayDevice device,
  required MqttDeviceApi api,
  required String beaconMac,
}) async {
  final waitFuture = api.waitFor(device, MqttMsgId.NOTIFY_MSG_ID_BLE_OTHER_INFO);
  await api.config(
    device,
    MqttMsgId.CONFIG_MSG_ID_BLE_OTHER_INFO,
    {'mac': beaconMac},
  );
  return waitFuture;
}

Future<MqttIncomingMessage?> requestBeaconInfo({
  required GatewayDevice device,
  required MqttDeviceApi api,
  required BeaconProductType type,
  required String beaconMac,
}) async {
  final notifyId = type.infoNotifyMsgId;
  if (notifyId == null) {
    return null;
  }
  final infoConfigId = type.connectMsgId + 2;
  final waitFuture = api.waitFor(device, notifyId);
  await api.config(device, infoConfigId, {'mac': beaconMac});
  return waitFuture;
}

MqttDeviceApi deviceApi() => AppController.instance.deviceApi;
