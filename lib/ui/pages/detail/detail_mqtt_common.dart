import 'package:flutter/material.dart';

import '../../../models/gateway_device.dart';
import '../../../mqtt/mqtt_device_api.dart';
import '../../../services/app_controller.dart';
import '../../widgets/ble_loading_overlay.dart';

export '../../../mqtt/mqtt_device_api.dart'
    show readInt, readDouble, readString, readStringList;

void showDetailSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(message),
      ),
    );
}

Future<T?> runMqttTask<T>(
  BuildContext context,
  Future<T> Function() task,
) {
  return runWithBleLoading(context, task);
}

mixin MqttDetailPageMixin<T extends StatefulWidget> on State<T> {
  AppController get controller => AppController.instance;

  MqttDeviceApi get api => controller.deviceApi;

  GatewayDevice get device;

  Future<void> loadWithFeedback(
    Future<void> Function() load, {
    VoidCallback? onTimeout,
  }) async {
    try {
      await runMqttTask(context, load);
    } catch (_) {
      if (!mounted) return;
      showDetailSnack(context, 'Request timed out');
      onTimeout?.call();
    }
  }

  Future<bool> saveWithFeedback(
    Future<bool> Function() save, {
    String successMessage = 'Set up succeed',
    String failureMessage = 'Set up failed',
  }) async {
    try {
      final ok = await runMqttTask(context, save);
      if (!mounted) return ok ?? false;
      showDetailSnack(context, (ok ?? false) ? successMessage : failureMessage);
      return ok ?? false;
    } on StateError catch (error) {
      if (!mounted) return false;
      final detail = error.message.trim();
      showDetailSnack(
        context,
        detail.isNotEmpty ? detail : failureMessage,
      );
      return false;
    } catch (_) {
      if (!mounted) return false;
      showDetailSnack(context, failureMessage);
      return false;
    }
  }
}

const relationshipOptions = [
  'Null',
  'Only MAC',
  'Only ADV Name',
  'Only RAW DATA',
  'ADV name&Raw data',
  'MAC&ADV name&Raw data',
  'ADV name | Raw data',
  'ADV NAME & MAC',
  'MAC/ADV name/Raw data',
];

const phyOptionsV1 = [
  '1M PHY(V4.2)',
  '1M PHY(V5.0)',
  '1M PHY(V4.2) & 1M PHY(V5.0)',
  'Coded PHY(V5.0)',
];

const phyOptionsV2 = [
  ...phyOptionsV1,
  '1M PHY&Coded PHY(V5.0)',
];

const duplicateFilterOptions = [
  'Disable',
  'MAC',
  'MAC+DATA TYPE',
  'MAC+RAW DATA',
];

const tlmVersionOptions = ['version 0', 'version 1', 'all'];

const pirDelayResponseOptions = [
  'low delay',
  'medium delay',
  'high delay',
  'all',
];

const pirDoorStatusOptions = ['close', 'open', 'all'];

const pirSensorSensitivityOptions = ['low', 'medium', 'high', 'all'];

const pirDetectionStatusOptions = [
  'no motion detected',
  'motion detected',
  'all',
];

const nanoTriggerTypeOptions = ['Normal type', 'Trigger type', 'All'];

List<String> otherRelationOptions(int ruleCount) {
  switch (ruleCount) {
    case 1:
      return const ['A'];
    case 2:
      return const ['A & B', 'A | B'];
    case 3:
      return const ['A & B & C', '(A & B) | C', 'A | B | C'];
    default:
      return const [];
  }
}

int otherRelationFromIndex(int ruleCount, int selectedIndex) {
  if (ruleCount <= 1) {
    return 0;
  }
  if (ruleCount == 2) {
    return selectedIndex + 1;
  }
  return selectedIndex + 3;
}

int otherRelationToIndex(int relation, int ruleCount) {
  if (ruleCount <= 1) {
    return 0;
  }
  if (ruleCount == 2) {
    return (relation - 1).clamp(0, 1);
  }
  return (relation - 3).clamp(0, 2);
}

const scanModeOptions = ['Active scan', 'Passive scan'];

const otaTypeOptions = ['WIFI firmware', 'Bluetooth firmware'];

String normalizeMac(String mac) => mac.toLowerCase().replaceAll(':', '');

String formatMac(String mac) {
  final normalized = normalizeMac(mac);
  if (normalized.length != 12) {
    return mac.toUpperCase();
  }
  final parts = <String>[];
  for (var i = 0; i < 12; i += 2) {
    parts.add(normalized.substring(i, i + 2));
  }
  return parts.join(':').toUpperCase();
}
