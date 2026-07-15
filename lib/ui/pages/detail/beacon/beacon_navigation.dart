import 'package:flutter/material.dart';

import '../../../../models/gateway_device.dart';
import '../device_detail_page.dart';

/// Returns to gateway detail, matching Android [backToDetail] on beacon pages.
void popToGatewayDetail(BuildContext context, GatewayDevice device) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(
      builder: (_) => DeviceDetailPage(device: device),
    ),
    (route) => route.isFirst,
  );
}

/// Pushes [page] and removes [BleManagerPage] from the stack when present.
void pushGatewayBeaconPage(
  BuildContext context,
  GatewayDevice device,
  Widget page, {
  bool replaceCurrentRoute = false,
}) {
  final route = MaterialPageRoute<void>(builder: (_) => page);
  if (replaceCurrentRoute) {
    Navigator.of(context).pushReplacement(route);
    return;
  }
  Navigator.of(context).push(route);
}

Widget beaconDisconnectAction({required VoidCallback onTap}) {
  return TextButton(
    onPressed: onTap,
    child: const Text(
      'Disconnect',
      style: TextStyle(color: Colors.white, fontSize: 15),
    ),
  );
}

Future<bool> confirmBeaconDisconnect(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: const Text(
        'Please confirm again whether to disconnect the gateway from BLE devices?',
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

String gatewayDetailTitle(GatewayDevice device) =>
    device.name.isNotEmpty ? device.name : device.mac;
