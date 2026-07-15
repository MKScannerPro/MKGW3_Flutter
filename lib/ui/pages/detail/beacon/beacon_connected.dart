import 'package:flutter/material.dart';

import '../../../../models/gateway_device.dart';
import '../../../../mqtt/mqtt_device_api.dart';
import '../../../../mqtt/mqtt_msg_id.dart';
import 'beacon_common.dart';
import 'beacon_connect.dart';
import 'beacon_hub_page.dart';
import 'beacon_navigation.dart';
import 'beacon_product_config.dart';
import 'beacon_types.dart';
import 'other_info_page.dart';

class ConnectedBleDevice {
  const ConnectedBleDevice({required this.type, required this.mac});

  final int type;
  final String mac;

  factory ConnectedBleDevice.fromJson(Map<String, dynamic> json) {
    return ConnectedBleDevice(
      type: readInt(json['type']),
      mac: (json['mac'] as String? ?? '').toLowerCase(),
    );
  }
}

BeaconProductType? productTypeFromAndroidConnected(int type) {
  switch (type) {
    case 1:
      return BeaconProductType.bxpBD;
    case 2:
      return BeaconProductType.bxpBCR;
    case 3:
      return BeaconProductType.bxpC;
    case 4:
      return BeaconProductType.bxpD;
    case 5:
      return BeaconProductType.bxpT;
    case 6:
      return BeaconProductType.bxpS;
    case 7:
      return BeaconProductType.pir;
    case 8:
      return BeaconProductType.tof;
    default:
      return null;
  }
}

Future<List<ConnectedBleDevice>> readConnectedBleList({
  required GatewayDevice device,
  required MqttDeviceApi api,
}) async {
  final data = await api.read(device, MqttMsgId.READ_MSG_ID_BLE_CONNECTED_LIST);
  if (data == null) return const [];
  final raw = data['ble_conn_list'];
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map(
        (item) => ConnectedBleDevice.fromJson(
          item.map((key, value) => MapEntry(key.toString(), value)),
        ),
      )
      .where((item) => item.mac.isNotEmpty)
      .toList();
}

Future<void> openConnectedBeaconPage({
  required BuildContext context,
  required GatewayDevice device,
  required MqttDeviceApi api,
  required ConnectedBleDevice connected,
  bool replaceCurrentRoute = false,
}) async {
  if (connected.type == 0) {
    final response = await requestOtherInfo(
      device: device,
      api: api,
      beaconMac: connected.mac,
    );
    if (!context.mounted || response == null) {
      throw StateError('Failed to read connected device info');
    }
    final info = OtherDeviceInfo.fromData(response.data);
    if (info.resultCode != 0) {
      throw StateError(info.resultMsg.isNotEmpty ? info.resultMsg : 'Setup failed');
    }
    pushGatewayBeaconPage(
      context,
      device,
      OtherInfoPage(device: device, otherInfo: info),
      replaceCurrentRoute: replaceCurrentRoute,
    );
    return;
  }

  final productType = productTypeFromAndroidConnected(connected.type);
  if (productType == null) {
    throw StateError('Unknown connected beacon type: ${connected.type}');
  }

  final infoNotify = productType.infoNotifyMsgId;
  if (infoNotify == null) {
    throw StateError('Unsupported connected beacon type');
  }

  final infoConfig = productType.connectMsgId + 2;
  final infoResponse = await beaconNotifyRequest(
    device: device,
    api: api,
    configMsgId: infoConfig,
    notifyMsgId: infoNotify,
    data: {'mac': connected.mac},
  );
  if (infoResponse == null || !infoResponse.isSuccess) {
    final msg = infoResponse?.resultMsg?.trim();
    throw StateError(
      (msg != null && msg.isNotEmpty)
          ? msg
          : 'Failed to read connected beacon info',
    );
  }

  // Keep INFO identity fields; STATUS only overlays battery / press / etc.
  var beaconInfo = BeaconInfo.fromData({
    ...infoResponse.data,
    'mac': connected.mac,
    'type': connected.type,
  });

  final statusConfig = productType.statusConfig;
  final statusNotify = productType.statusNotify;
  if (statusConfig != null && statusNotify != null) {
    final statusResponse = await beaconNotifyRequest(
      device: device,
      api: api,
      configMsgId: statusConfig,
      notifyMsgId: statusNotify,
      data: {'mac': connected.mac},
    );
    if (statusResponse != null && statusResponse.isSuccess) {
      beaconInfo = beaconInfo.mergeStatus(statusResponse.data);
    }
  }

  if (!context.mounted) return;
  pushGatewayBeaconPage(
    context,
    device,
    BeaconProductPage(
      device: device,
      beaconInfo: beaconInfo,
      productType: productType,
    ),
    replaceCurrentRoute: replaceCurrentRoute,
  );
}

/// Reads 2201 and opens the connected beacon page, or [onEmpty] when none.
Future<void> navigateManageBleDevices({
  required BuildContext context,
  required GatewayDevice device,
  required MqttDeviceApi api,
  required Widget Function() bleManagerBuilder,
}) async {
  final connected = await readConnectedBleList(device: device, api: api);
  if (!context.mounted) return;
  if (connected.isEmpty) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => bleManagerBuilder()),
    );
    return;
  }
  await openConnectedBeaconPage(
    context: context,
    device: device,
    api: api,
    connected: connected.first,
  );
}
