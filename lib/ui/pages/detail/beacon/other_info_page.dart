import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../models/gateway_device.dart';
import '../../../../mqtt/mqtt_message.dart';
import '../../../../mqtt/mqtt_msg_id.dart';
import '../../../widgets/device_detail/settings_widgets.dart';
import 'beacon_connect.dart';
import 'beacon_types.dart';
import 'beacon_dfu_page.dart';
import '../../../../mqtt/mqtt_device_api.dart';
import '../detail_mqtt_common.dart';

class OtherInfoPage extends StatefulWidget {
  const OtherInfoPage({
    super.key,
    required this.device,
    required this.otherInfo,
  });

  final GatewayDevice device;
  final OtherDeviceInfo otherInfo;

  @override
  State<OtherInfoPage> createState() => _OtherInfoPageState();
}

class _OtherInfoPageState extends State<OtherInfoPage>
    with MqttDetailPageMixin<OtherInfoPage> {
  @override
  GatewayDevice get device => widget.device;

  late List<_CharRow> _rows;
  StreamSubscription<MqttIncomingMessage>? _notifySub;

  @override
  void initState() {
    super.initState();
    _rows = _buildRows(widget.otherInfo);
    _notifySub = controller.mqttMessages.listen(_onMessage);
  }

  @override
  void dispose() {
    _notifySub?.cancel();
    super.dispose();
  }

  List<_CharRow> _buildRows(OtherDeviceInfo info) {
    final rows = <_CharRow>[];
    for (final service in info.services) {
      rows.add(_CharRow.service(service.serviceUuid));
      for (final char in service.characteristics) {
        rows.add(
          _CharRow.characteristic(
            mac: info.mac,
            serviceUuid: service.serviceUuid,
            charUuid: char.charUuid,
            properties: char.properties,
            notifyEnabled: char.notifyStatus == 1,
          ),
        );
      }
    }
    return rows;
  }

  void _onMessage(MqttIncomingMessage message) {
    if (message.mac.toLowerCase() != device.mac.toLowerCase()) return;
    if (message.msgId == MqttMsgId.NOTIFY_MSG_ID_BLE_OTHER_NOTIFY_CHAR_VALUE) {
      final service = readString(message.data['service_uuid']);
      final char = readString(message.data['char_uuid']);
      final value = readString(message.data['char_value']);
      setState(() {
        for (final row in _rows) {
          if (row.isChar &&
              row.serviceUuid == service &&
              row.charUuid == char) {
            row.lastValue = value;
          }
        }
      });
    }
    if (message.msgId == MqttMsgId.NOTIFY_MSG_ID_BLE_OTHER_CHANGE_NOTIFY_ENABLE) {
      final service = readString(message.data['service_uuid']);
      final char = readString(message.data['char_uuid']);
      final enabled = readInt(message.data['notify_en']) == 1;
      setState(() {
        for (final row in _rows) {
          if (row.isChar &&
              row.serviceUuid == service &&
              row.charUuid == char) {
            row.notifyEnabled = enabled;
          }
        }
      });
    }
  }

  Future<void> _disconnect() async {
    final ok = await saveWithFeedback(
      () => disconnectBeacon(
        device: device,
        api: api,
        beaconMac: widget.otherInfo.mac,
      ),
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  Future<void> _toggleNotify(_CharRow row) async {
    final newValue = !row.notifyEnabled;
    await saveWithFeedback(
      () => api.config(
        device,
        MqttMsgId.CONFIG_MSG_ID_BLE_OTHER_CHANGE_NOTIFY_ENABLE,
        {
          'mac': row.mac,
          'service_uuid': row.serviceUuid,
          'char_uuid': row.charUuid,
          'notify_en': newValue ? 1 : 0,
        },
      ),
    );
  }

  Future<void> _readChar(_CharRow row) async {
    final response = await runMqttTask(
      context,
      () async {
        final wait = api.waitFor(
          device,
          MqttMsgId.NOTIFY_MSG_ID_BLE_OTHER_READ_CHAR_VALUE,
        );
        await api.config(
          device,
          MqttMsgId.CONFIG_MSG_ID_BLE_OTHER_READ_CHAR_VALUE,
          {
            'mac': row.mac,
            'service_uuid': row.serviceUuid,
            'char_uuid': row.charUuid,
          },
        );
        return wait;
      },
    );
    if (!mounted || response == null) return;
    setState(() {
      row.lastValue = readString(response.data['char_value']);
    });
  }

  Future<void> _writeChar(_CharRow row) async {
    final ctrl = TextEditingController(text: row.lastValue);
    final hex = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Write Characteristic'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Hex value'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ctrl.text),
            child: const Text('Write'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (hex == null) return;
    await saveWithFeedback(
      () => api.config(
        device,
        MqttMsgId.CONFIG_MSG_ID_BLE_OTHER_WRITE_CHAR_VALUE,
        {
          'mac': row.mac,
          'service_uuid': row.serviceUuid,
          'char_uuid': row.charUuid,
          'char_value': hex.trim(),
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Other GATT',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('MAC: ${widget.otherInfo.mac}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: BlueValueButton(
                        text: 'Disconnect',
                        onTap: _disconnect,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: BlueValueButton(
                        text: 'DFU',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => BeaconDfuPage(
                              device: device,
                              beaconMac: widget.otherInfo.mac,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ..._rows.map((row) {
            if (!row.isChar) {
              return SettingsCard(
                child: Text(
                  'Service ${row.serviceUuid}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              );
            }
            return SettingsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.charUuid!, style: const TextStyle(fontSize: 13)),
                  if (row.lastValue.isNotEmpty)
                    Text('Value: ${row.lastValue}',
                        style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 6),
                  SettingsSwitchRow(
                    label: 'Notify',
                    value: row.notifyEnabled,
                    onChanged: (_) => _toggleNotify(row),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: BlueValueButton(
                          text: 'Read',
                          onTap: () => _readChar(row),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: BlueValueButton(
                          text: 'Write',
                          onTap: () => _writeChar(row),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _CharRow {
  _CharRow.service(this.serviceUuid)
      : isChar = false,
        mac = '',
        charUuid = null,
        properties = 0,
        notifyEnabled = false,
        lastValue = '';

  _CharRow.characteristic({
    required this.mac,
    required this.serviceUuid,
    required this.charUuid,
    required this.properties,
    required this.notifyEnabled,
  }) : isChar = true,
        lastValue = '';

  final bool isChar;
  final String mac;
  final String serviceUuid;
  final String? charUuid;
  final int properties;
  bool notifyEnabled;
  String lastValue;
}
