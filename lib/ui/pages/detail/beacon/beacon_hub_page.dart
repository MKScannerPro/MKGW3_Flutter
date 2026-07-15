import 'package:flutter/material.dart';

import '../../../../models/gateway_device.dart';
import '../../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../../widgets/device_detail/settings_widgets.dart';
import '../detail_mqtt_common.dart';
import 'beacon_common.dart';
import 'beacon_navigation.dart';
import 'beacon_product_config.dart';
import 'beacon_sub_pages.dart';
import 'beacon_types.dart';

/// Main configuration hub after gateway BLE connect, aligned with Android *GW3Activity.
class BeaconProductPage extends StatefulWidget {
  const BeaconProductPage({
    super.key,
    required this.device,
    required this.beaconInfo,
    required this.productType,
  });

  final GatewayDevice device;
  final BeaconInfo beaconInfo;
  final BeaconProductType productType;

  @override
  State<BeaconProductPage> createState() => _BeaconProductPageState();
}

class _BeaconProductPageState extends State<BeaconProductPage>
    with MqttDetailPageMixin<BeaconProductPage>, BeaconPageMixin {
  @override
  GatewayDevice get device => widget.device;

  late BeaconInfo _info = widget.beaconInfo;
  int _batteryAdvMode = 0;

  String get _mac => _info.mac;

  @override
  void initState() {
    super.initState();
    initBeaconDisconnectListener();
    if (widget.productType.batteryModeMsgIds != null &&
        _info.supportsBatteryAdvMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadBatteryMode();
      });
    }
  }

  @override
  void dispose() {
    disposeBeaconDisconnectListener();
    super.dispose();
  }

  Future<void> _loadBatteryMode() async {
    final ids = widget.productType.batteryModeMsgIds;
    if (ids == null) return;
    final response = await runMqttTask(
      context,
      () => beaconNotifyRequest(
        device: device,
        api: api,
        configMsgId: ids.readConfig,
        notifyMsgId: ids.readNotify,
        data: {'mac': _mac},
      ),
    );
    if (!mounted || response == null) return;
    setState(() => _batteryAdvMode = readInt(response.data['batt_adv_mode']));
  }

  Future<void> _saveBatteryMode(int mode) async {
    final ids = widget.productType.batteryModeMsgIds;
    if (ids == null) return;
    final ok = await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: ids.writeConfig,
        notifyMsgId: ids.writeNotify,
        data: {'mac': _mac, 'batt_adv_mode': mode},
      ),
    );
    if (ok && mounted) setState(() => _batteryAdvMode = mode);
  }

  Future<void> _readStatus() async {
    await refreshBeaconStatus(
      type: widget.productType,
      beaconMac: _mac,
      current: _info,
      onUpdated: (info) => setState(() => _info = info),
    );
  }

  Future<void> _dismissAlarm() async {
    final config = widget.productType.dismissAlarmConfig;
    if (config == null) return;
    await saveWithFeedback(
      () => api.config(device, config, {'mac': _mac}),
    );
    await _readStatus();
  }

  Future<void> _clearPressEvent(int type) async {
    final config = widget.productType.clearPressEventConfig;
    final notify = widget.productType.clearPressEventNotify;
    if (config == null || notify == null) return;
    final ok = await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: config,
        notifyMsgId: notify,
        data: {'mac': _mac, 'type': type},
      ),
    );
    if (ok) await _readStatus();
  }

  void _openAccData() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BeaconAccDataPage(
          device: device,
          beaconMac: _mac,
          productType: widget.productType,
        ),
      ),
    );
  }

  void _openAccParams() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BeaconAccParamsPage(
          device: device,
          beaconMac: _mac,
          productType: widget.productType,
        ),
      ),
    );
  }

  void _openAdvParams() {
    final isMkSimple = widget.productType == BeaconProductType.pir ||
        widget.productType == BeaconProductType.tof;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => isMkSimple
            ? BeaconMkAdvParamsPage(
                device: device,
                beaconMac: _mac,
                productType: widget.productType,
              )
            : BeaconAdvParamsPage(
                device: device,
                beaconMac: _mac,
                productType: widget.productType,
              ),
      ),
    );
  }

  void _openRemoteReminder() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BeaconRemoteReminderPage(
          device: device,
          beaconMac: _mac,
          productType: widget.productType,
        ),
      ),
    );
  }

  void _openThSampleRate() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BeaconThSampleRatePage(
          device: device,
          beaconMac: _mac,
          productType: widget.productType,
        ),
      ),
    );
  }

  void _openThStream({required bool history}) {
    final ids = history
        ? widget.productType.thHistoryMsgIds
        : widget.productType.thRealtimeMsgIds;
    if (ids == null || ids.dataNotify == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BeaconStreamDataPage(
          device: device,
          beaconMac: _mac,
          title: history ? 'TH history data' : 'TH realtime data',
          enableConfig: ids.enableConfig,
          enableNotify: ids.enableNotify,
          dataNotify: ids.dataNotify!,
          // History notify (e.g. 3514) uses data.history[]; realtime uses
          // top-level temperature/humidity. Support both shapes.
          formatRows: (data) {
            final historyList = data['history'];
            if (historyList is List) {
              return [
                for (final item in historyList)
                  if (item is Map)
                    _formatThSample(Map<String, dynamic>.from(item)),
              ];
            }
            return [_formatThSample(data)];
          },
        ),
      ),
    );
  }

  static String _formatThSample(Map<String, dynamic> data) {
    final t = readDouble(data['temperature']);
    final h = readDouble(data['humidity']);
    final ts = readInt(data['timestamp']);
    if (ts > 0) {
      final dt = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
      final stamp =
          '${dt.year.toString().padLeft(4, '0')}-'
          '${dt.month.toString().padLeft(2, '0')}-'
          '${dt.day.toString().padLeft(2, '0')} '
          '${dt.hour.toString().padLeft(2, '0')}:'
          '${dt.minute.toString().padLeft(2, '0')}:'
          '${dt.second.toString().padLeft(2, '0')}';
      return '$stamp  T:$t  H:$h';
    }
    return 'T:$t  H:$h';
  }

  void _openAlarmEvents() {
    final ids = widget.productType.alarmEventMsgIds;
    if (ids == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BeaconStreamDataPage(
          device: device,
          beaconMac: _mac,
          title: 'Alarm event data',
          enableConfig: ids.enableConfig,
          enableNotify: ids.enableNotify,
          dataNotify: ids.dataNotify,
        ),
      ),
    );
  }

  void _openMotionEvents() {
    final ids = widget.productType.motionEventMsgIds;
    if (ids == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BeaconCountEventPage(
          device: device,
          beaconMac: _mac,
          title: 'Motion event data',
          countLabel: 'Motion event count',
          readConfig: ids.readConfig,
          readNotify: ids.readNotify,
          clearConfig: ids.clearConfig,
          clearNotify: ids.clearNotify,
        ),
      ),
    );
  }

  void _openHallEvents() {
    final ids = widget.productType.hallEventMsgIds;
    if (ids == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BeaconCountEventPage(
          device: device,
          beaconMac: _mac,
          title: 'Hall sensor data',
          countLabel: 'Hall trigger event count',
          readConfig: ids.readConfig,
          readNotify: ids.readNotify,
          clearConfig: ids.clearConfig,
          clearNotify: ids.clearNotify,
        ),
      ),
    );
  }

  void _openPirData() {
    final ids = widget.productType.pirDataMsgIds;
    if (ids == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BeaconStreamDataPage(
          device: device,
          beaconMac: _mac,
          title: 'PIR sensor data',
          enableConfig: ids.enableConfig,
          enableNotify: ids.enableNotify,
          dataNotify: ids.dataNotify,
          formatRow: (data) {
            // Android stamps receive time locally for each notify.
            final ts = readInt(data['timestamp']);
            final dt = ts > 0
                ? DateTime.fromMillisecondsSinceEpoch(ts * 1000)
                : DateTime.now();
            final stamp =
                '${dt.year.toString().padLeft(4, '0')}-'
                '${dt.month.toString().padLeft(2, '0')}-'
                '${dt.day.toString().padLeft(2, '0')} '
                '${dt.hour.toString().padLeft(2, '0')}:'
                '${dt.minute.toString().padLeft(2, '0')}:'
                '${dt.second.toString().padLeft(2, '0')}';
            final door = readInt(data['hall_status']) == 1
                ? 'Door open'
                : 'Door close';
            final pir = readInt(data['pir_status']) == 1
                ? 'occupied'
                : 'not occupied';
            return '$stamp  $door/$pir';
          },
        ),
      ),
    );
  }

  void _openPirParams() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            BeaconPirParamsPage(device: device, beaconMac: _mac),
      ),
    );
  }

  void _openTofData() {
    final ids = widget.productType.tofDataMsgIds;
    if (ids == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BeaconStreamDataPage(
          device: device,
          beaconMac: _mac,
          title: 'TOF sensor data',
          enableConfig: ids.enableConfig,
          enableNotify: ids.enableNotify,
          dataNotify: ids.dataNotify,
          formatRow: (data) => 'Distance:${readInt(data['distance'])}',
        ),
      ),
    );
  }

  void _openTofParams() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            BeaconTofParamsPage(device: device, beaconMac: _mac),
      ),
    );
  }

  List<Widget> _infoExtraRows() {
    final type = widget.productType;
    final rows = <Widget>[];
    if (type == BeaconProductType.bxpBD || type == BeaconProductType.bxpBCR) {
      // Always show battery; FW > V1 uses voltage/level like Android.
      if (_info.supportsBatteryAdvMode) {
        rows.add(
          beaconInfoRow(
            'Battery voltage/level',
            '${_info.batteryMv}mv/${_info.batteryLevel}%',
          ),
        );
      } else {
        rows.add(beaconInfoRow('Battery', '${_info.batteryMv}mV'));
      }
      rows.add(beaconInfoRow('Alarm status', _info.alarmStatusText));
      rows.add(
        beaconCountClearRow(
          label: 'Single press',
          value: '${_info.singleAlarmNum}',
          onClear: () => _clearPressEvent(0),
        ),
      );
      rows.add(
        beaconCountClearRow(
          label: 'Double press',
          value: '${_info.doubleAlarmNum}',
          onClear: () => _clearPressEvent(1),
        ),
      );
      rows.add(
        beaconCountClearRow(
          label: 'Long press',
          value: '${_info.longAlarmNum}',
          onClear: () => _clearPressEvent(2),
        ),
      );
    } else if (type == BeaconProductType.bxpC) {
      if (_info.batteryLevel > 0) {
        rows.add(beaconInfoRow('Battery', '${_info.batteryLevel}%'));
      }
      rows.add(beaconInfoRow('Sensor state', _info.sensorStateText));
    } else if (type == BeaconProductType.bxpT || type == BeaconProductType.bxpS) {
      if (_info.supportsBatteryAdvMode) {
        rows.add(
          beaconInfoRow(
            'Battery voltage/level',
            '${_info.batteryMv}mv/${_info.batteryLevel}%',
          ),
        );
      } else if (_info.batteryMv > 0) {
        rows.add(beaconInfoRow('Battery', '${_info.batteryMv} mV'));
      }
      rows.add(beaconInfoRow('Sensor state', _info.sensorStateText));
    } else if (type == BeaconProductType.pir) {
      rows.add(beaconInfoRow('Runtime', '${_info.runTime}s'));
    }
    return rows;
  }

  List<Widget> _menuRows() {
    final type = widget.productType;
    final rows = <Widget>[];

    void add(String title, VoidCallback onTap) {
      rows.add(SettingsNavRow(title: title, onTap: onTap));
    }

    if (type.statusConfig != null) {
      add('Read status', _readStatus);
    }
    if (type.dismissAlarmConfig != null) {
      add('Dismiss alarm', _dismissAlarm);
    }
    if (type.batteryModeMsgIds != null && _info.supportsBatteryAdvMode) {
      rows.add(
        SettingsNavRow(
          title: 'Battery adv mode',
          trailing: batteryAdvModeLabels[
              _batteryAdvMode.clamp(0, batteryAdvModeLabels.length - 1)],
          onTap: () async {
            final picked = await showBottomPicker(
              context: context,
              options: batteryAdvModeLabels,
              selectedIndex: _batteryAdvMode,
            );
            if (picked != null) await _saveBatteryMode(picked);
          },
        ),
      );
    }
    if (type.remoteReminderConfig != null) {
      add('Remote reminder', _openRemoteReminder);
    }
    if (type.thRealtimeMsgIds != null) {
      add('TH realtime data', () => _openThStream(history: false));
    }
    if (type.thHistoryMsgIds != null) {
      add('TH history data', () => _openThStream(history: true));
    }
    if (type.accEnableConfig != null) {
      add('Accelerometer data', _openAccData);
    }
    if (type.accParamsMsgIds != null) {
      add('Accelerometer parameters', _openAccParams);
    }
    if (type.motionEventMsgIds != null) {
      add('Motion event data', _openMotionEvents);
    }
    if (type.alarmEventMsgIds != null) {
      add('Alarm event data', _openAlarmEvents);
    }
    if (type.hallEventMsgIds != null) {
      add('Hall sensor data', _openHallEvents);
    }
    if (type.thSampleRateMsgIds != null) {
      add('TH sample rate', _openThSampleRate);
    }
    if (type.advParamsMsgIds != null) {
      add('Advertisement parameters', _openAdvParams);
    }
    if (type.pirDataMsgIds != null) {
      add('PIR sensor data', _openPirData);
    }
    if (type.pirParamsMsgIds != null) {
      add('PIR sensor parameters', _openPirParams);
    }
    if (type.tofDataMsgIds != null) {
      add('TOF sensor data', _openTofData);
    }
    if (type.tofParamsMsgIds != null) {
      add('TOF sensor parameters', _openTofParams);
    }

    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final menu = _menuRows();
    final type = widget.productType;
    final customBattery = type == BeaconProductType.bxpBD ||
        type == BeaconProductType.bxpBCR ||
        type == BeaconProductType.bxpC ||
        type == BeaconProductType.bxpT ||
        type == BeaconProductType.bxpS;
    return DetailScaffold(
      title: gatewayDetailTitle(device),
      onBack: backToGatewayDetail,
      actions: [
        beaconDisconnectAction(onTap: () => disconnectBeaconMac(_mac)),
      ],
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          beaconInfoCard(
            _info,
            extraRows: _infoExtraRows(),
            showBattery: !customBattery,
          ),
          if (menu.isNotEmpty) beaconNavCard(menu),
          beaconActionsCard(
            onPowerOff: widget.productType.powerOffMsgId != 0
                ? () => powerOffBeacon(
                      type: widget.productType,
                      beaconMac: _mac,
                    )
                : null,
            onDfu: () => openDfu(
              _mac,
              beaconType: widget.productType.dfuBeaconType,
            ),
          ),
        ],
      ),
    );
  }
}
