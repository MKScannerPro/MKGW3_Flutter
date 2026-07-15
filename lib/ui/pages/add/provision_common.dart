import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mkgw3_flutter/ble/mkgw3.dart';

import '../../theme/device_detail_theme.dart';
import '../../widgets/ble_loading_overlay.dart';

mixin ProvisionDisconnectMixin<T extends StatefulWidget> on State<T> {
  StreamSubscription<Mkgw3DisconnectEvent>? _disconnectSub;

  Mkgw3DeviceSession get provisionSession;

  /// Return true to suppress the default "pop to first + snackbar" behavior.
  /// Used while intentionally exiting config mode (gateway will disconnect BLE).
  bool get ignoreProvisionDisconnect => false;

  void onProvisionDisconnected() {
    if (!mounted || ignoreProvisionDisconnect) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('BLE disconnected')),
    );
  }

  @override
  void initState() {
    super.initState();
    _disconnectSub = provisionSession.client.disconnectEvents.listen((_) {
      onProvisionDisconnected();
    });
  }

  @override
  void dispose() {
    _disconnectSub?.cancel();
    super.dispose();
  }
}

void showProvisionSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(message),
      ),
    );
}

Future<T?> runProvisionTask<T>(
  BuildContext context,
  Future<T> Function() task,
) {
  return runWithBleLoading(context, task);
}

class SettingsWideTextField extends StatelessWidget {
  const SettingsWideTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.obscureText = false,
    this.keyboardType,
    this.maxLength,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final bool obscureText;
  final TextInputType? keyboardType;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null)
          Text(
            label!,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: DeviceDetailTheme.textPrimary,
            ),
          ),
        if (label != null) const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          maxLength: maxLength,
          inputFormatters: inputFormatters,
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
            isDense: true,
            border: const UnderlineInputBorder(),
          ),
        ),
      ],
    );
  }
}
