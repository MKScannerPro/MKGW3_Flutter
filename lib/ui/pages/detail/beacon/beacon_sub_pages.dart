import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../models/gateway_device.dart';
import '../../../../mqtt/mqtt_message.dart';
import '../../../widgets/device_detail/bottom_picker_dialog.dart';
import '../../../widgets/device_detail/settings_widgets.dart';
import '../../add/provision_common.dart';
import '../detail_mqtt_common.dart';
import 'beacon_common.dart';
import 'beacon_product_config.dart';
import 'beacon_types.dart';

class BeaconAccDataPage extends StatefulWidget {
  const BeaconAccDataPage({
    super.key,
    required this.device,
    required this.beaconMac,
    required this.productType,
  });

  final GatewayDevice device;
  final String beaconMac;
  final BeaconProductType productType;

  @override
  State<BeaconAccDataPage> createState() => _BeaconAccDataPageState();
}

class _BeaconAccDataPageState extends State<BeaconAccDataPage>
    with MqttDetailPageMixin<BeaconAccDataPage> {
  @override
  GatewayDevice get device => widget.device;

  bool _syncing = false;
  final _rows = <String>[];
  StreamSubscription<MqttIncomingMessage>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = controller.mqttMessages.listen(_onMessage);
  }

  @override
  void dispose() {
    if (_syncing) _setSync(false);
    _sub?.cancel();
    super.dispose();
  }

  void _onMessage(MqttIncomingMessage message) {
    if (message.mac.toLowerCase() != device.mac.toLowerCase()) return;
    final dataNotify = widget.productType.accDataNotify;
    if (dataNotify == null || message.msgId != dataNotify) return;
    final x = readInt(message.data['x_axis_data']);
    final y = readInt(message.data['y_axis_data']);
    final z = readInt(message.data['z_axis_data']);
    setState(() {
      _rows.insert(0, 'X:$x  Y:$y  Z:$z');
      if (_rows.length > 200) _rows.removeLast();
    });
  }

  Future<void> _setSync(bool enable) async {
    final config = widget.productType.accEnableConfig;
    final notify = widget.productType.accEnableNotify;
    if (config == null || notify == null) return;
    final ok = await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: config,
        notifyMsgId: notify,
        data: {'mac': widget.beaconMac, 'switch_value': enable ? 1 : 0},
      ),
    );
    if (!mounted || !ok) return;
    setState(() {
      _syncing = enable;
      if (!enable) return;
      _rows.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Accelerometer data',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: BlueValueButton(
              text: _syncing ? 'Stop' : 'Sync',
              onTap: () => _setSync(!_syncing),
            ),
          ),
          ..._rows.map(
            (row) => SettingsCard(
              margin: const EdgeInsets.only(bottom: 6),
              child: Text(row),
            ),
          ),
        ],
      ),
    );
  }
}

class BeaconAccParamsPage extends StatefulWidget {
  const BeaconAccParamsPage({
    super.key,
    required this.device,
    required this.beaconMac,
    required this.productType,
  });

  final GatewayDevice device;
  final String beaconMac;
  final BeaconProductType productType;

  @override
  State<BeaconAccParamsPage> createState() => _BeaconAccParamsPageState();
}

class _BeaconAccParamsPageState extends State<BeaconAccParamsPage>
    with MqttDetailPageMixin<BeaconAccParamsPage> {
  @override
  GatewayDevice get device => widget.device;

  int _sampleRate = 0;
  int _fullScale = 0;
  final _sensitivityCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _sensitivityCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final ids = widget.productType.accParamsMsgIds;
    if (ids == null) return;
    await loadWithFeedback(() async {
      final response = await runMqttTask(
        context,
        () => beaconNotifyRequest(
          device: device,
          api: api,
          configMsgId: ids.readConfig,
          notifyMsgId: ids.readNotify,
          data: {'mac': widget.beaconMac},
        ),
      );
      if (!mounted || response == null) return;
      setState(() {
        _sampleRate = readInt(response.data['sampling_rate']);
        _fullScale = readInt(response.data['full_scale']);
        _sensitivityCtrl.text =
            readInt(response.data['sensitivity']).toString();
      });
    });
  }

  String get _sensitivityHint {
    switch (_fullScale) {
      case 0:
        return '1-20';
      case 1:
        return '1-40';
      case 2:
        return '1-80';
      case 3:
        return '1-160';
      default:
        return '1-20';
    }
  }

  bool _validate() {
    final value = int.tryParse(_sensitivityCtrl.text.trim());
    if (value == null) return false;
    final parts = _sensitivityHint.split('-');
    final min = int.parse(parts[0]);
    final max = int.parse(parts[1]);
    return value >= min && value <= max;
  }

  Future<void> _save() async {
    if (!_validate()) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    final ids = widget.productType.accParamsMsgIds;
    if (ids == null) return;
    await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: ids.writeConfig,
        notifyMsgId: ids.writeNotify,
        data: {
          'mac': widget.beaconMac,
          'full_scale': _fullScale,
          'sampling_rate': _sampleRate,
          'sensitivity': int.parse(_sensitivityCtrl.text.trim()),
        },
      ),
    );
  }

  Future<void> _pickSampleRate() async {
    final picked = await showBottomPicker(
      context: context,
      options: accSampleRateLabels,
      selectedIndex: _sampleRate.clamp(0, accSampleRateLabels.length - 1),
    );
    if (picked != null) setState(() => _sampleRate = picked);
  }

  Future<void> _pickFullScale() async {
    final picked = await showBottomPicker(
      context: context,
      options: accFullScaleLabels,
      selectedIndex: _fullScale.clamp(0, accFullScaleLabels.length - 1),
    );
    if (picked != null) setState(() => _fullScale = picked);
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Accelerometer parameters',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: Column(
              children: [
                SettingsNavRow(
                  title: 'Sample rate',
                  trailing: accSampleRateLabels[_sampleRate.clamp(
                    0,
                    accSampleRateLabels.length - 1,
                  )],
                  onTap: _pickSampleRate,
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'Full scale',
                  trailing: accFullScaleLabels[_fullScale.clamp(
                    0,
                    accFullScaleLabels.length - 1,
                  )],
                  onTap: _pickFullScale,
                ),
                const SettingsDivider(),
                SettingsWideTextField(
                  controller: _sensitivityCtrl,
                  label: 'Sensitivity (×100mg)',
                  hint: _sensitivityHint,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 8),
                BlueValueButton(text: 'Save', onTap: _save),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AdvSlotState {
  AdvSlotState({
    required this.channel,
    this.channelType = 0xFF,
    this.triggerType = 0,
    this.txPower = 0,
    this.advInterval = 10,
    this.enabled = false,
  });

  final int channel;
  int channelType;
  int triggerType;
  int txPower;
  int advInterval;
  bool enabled;
}

class BeaconAdvParamsPage extends StatefulWidget {
  const BeaconAdvParamsPage({
    super.key,
    required this.device,
    required this.beaconMac,
    required this.productType,
  });

  final GatewayDevice device;
  final String beaconMac;
  final BeaconProductType productType;

  @override
  State<BeaconAdvParamsPage> createState() => _BeaconAdvParamsPageState();
}

class _BeaconAdvParamsPageState extends State<BeaconAdvParamsPage>
    with MqttDetailPageMixin<BeaconAdvParamsPage> {
  @override
  GatewayDevice get device => widget.device;

  late final List<AdvSlotState> _slots =
      List.generate(6, (i) => AdvSlotState(channel: i));
  final _intervalCtrls =
      List.generate(6, (_) => TextEditingController(text: '10'));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    for (final c in _intervalCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final ids = widget.productType.advParamsMsgIds;
    if (ids == null) return;
    await loadWithFeedback(() async {
      final response = await runMqttTask(
        context,
        () => beaconNotifyRequest(
          device: device,
          api: api,
          configMsgId: ids.readConfig,
          notifyMsgId: ids.readNotify,
          data: {'mac': widget.beaconMac},
        ),
      );
      if (!mounted || response == null) return;
      final params = response.data['adv_param'];
      if (params is! List) return;
      setState(() {
        for (final item in params) {
          if (item is! Map) continue;
          final channel = readInt(item['channel']);
          if (channel < 0 || channel >= 6) continue;
          final slot = _slots[channel];
          slot.channelType = readInt(item['channel_type'], defaultValue: 0xFF);
          slot.triggerType = readInt(item['trigger_type']);
          slot.txPower = readInt(item['tx_power']);
          slot.advInterval = readInt(item['adv_interval'], defaultValue: 1000);
          slot.enabled = slot.channelType != 0xFF;
          _intervalCtrls[channel].text =
              (slot.advInterval ~/ 100).clamp(1, 100).toString();
        }
      });
    });
  }

  Future<void> _saveSlot(int index) async {
    final ids = widget.productType.advParamsMsgIds;
    if (ids == null) return;
    final slot = _slots[index];
    final interval = int.tryParse(_intervalCtrls[index].text.trim()) ?? 10;
    await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: ids.writeConfig,
        notifyMsgId: ids.writeNotify,
        data: {
          'mac': widget.beaconMac,
          'channel': slot.channel,
          'adv_interval': interval * 100,
          'tx_power': slot.txPower,
        },
      ),
    );
  }

  Future<void> _pickTxPower(int index) async {
    final labels = txPowerOptions.map((v) => '$v dBm').toList();
    final current = txPowerOptions.indexOf(_slots[index].txPower);
    final picked = await showBottomPicker(
      context: context,
      options: labels,
      selectedIndex: current < 0 ? 0 : current,
    );
    if (picked != null) {
      setState(() => _slots[index].txPower = txPowerOptions[picked]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Advertisement parameters',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          for (var i = 0; i < _slots.length; i++)
            if (_slots[i].enabled) ...[
              SettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Slot ${i + 1}: ${channelTypeLabel(_slots[i].channelType)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text('Trigger: ${triggerTypeLabel(_slots[i].triggerType)}'),
                    const SettingsDivider(),
                    SettingsNavRow(
                      title: 'Tx power',
                      trailing: '${_slots[i].txPower} dBm',
                      onTap: () => _pickTxPower(i),
                    ),
                    const SettingsDivider(),
                    SettingsWideTextField(
                      controller: _intervalCtrls[i],
                      label: 'Adv interval (×100ms)',
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 8),
                    BlueValueButton(
                      text: 'Config',
                      onTap: () => _saveSlot(i),
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

/// MK PIR / TOF adv params: flat `tx_power` + `adv_interval` (not slot list).
class BeaconMkAdvParamsPage extends StatefulWidget {
  const BeaconMkAdvParamsPage({
    super.key,
    required this.device,
    required this.beaconMac,
    required this.productType,
  });

  final GatewayDevice device;
  final String beaconMac;
  final BeaconProductType productType;

  @override
  State<BeaconMkAdvParamsPage> createState() => _BeaconMkAdvParamsPageState();
}

class _BeaconMkAdvParamsPageState extends State<BeaconMkAdvParamsPage>
    with MqttDetailPageMixin<BeaconMkAdvParamsPage> {
  @override
  GatewayDevice get device => widget.device;

  static const _txPowerLabels = [
    '-40 dBm',
    '-20 dBm',
    '-16 dBm',
    '-12 dBm',
    '-8 dBm',
    '-4 dBm',
    '0 dBm',
    '4 dBm',
  ];

  final _intervalCtrl = TextEditingController();
  /// UI picker index into [_txPowerLabels] (0 = -40 dBm … 7 = 4 dBm).
  int _txPowerUiIndex = 6;

  int get _maxInterval =>
      widget.productType == BeaconProductType.tof ? 86400 : 100;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _intervalCtrl.dispose();
    super.dispose();
  }

  /// Device protocol value ↔ UI index: UI = 7 - protocol (Android MKAdvParams).
  int _protocolToUiIndex(int protocolTxPower) {
    var value = protocolTxPower;
    if (value == 8) value = 7;
    return (7 - value).clamp(0, _txPowerLabels.length - 1);
  }

  int get _protocolTxPower => 7 - _txPowerUiIndex;

  Future<void> _load() async {
    final ids = widget.productType.advParamsMsgIds;
    if (ids == null) return;
    await loadWithFeedback(() async {
      final response = await runMqttTask(
        context,
        () => beaconNotifyRequest(
          device: device,
          api: api,
          configMsgId: ids.readConfig,
          notifyMsgId: ids.readNotify,
          data: {'mac': widget.beaconMac},
        ),
      );
      if (!mounted || response == null) return;
      if (readInt(response.data['result_code']) != 0) {
        if (mounted) showDetailSnack(context, 'Setup failed');
        return;
      }
      setState(() {
        _txPowerUiIndex = _protocolToUiIndex(readInt(response.data['tx_power']));
        _intervalCtrl.text = readInt(response.data['adv_interval']).toString();
      });
    });
  }

  Future<void> _pickTxPower() async {
    final picked = await showBottomPicker(
      context: context,
      options: _txPowerLabels,
      selectedIndex: _txPowerUiIndex,
    );
    if (picked != null) {
      setState(() => _txPowerUiIndex = picked);
    }
  }

  Future<void> _save() async {
    final ids = widget.productType.advParamsMsgIds;
    if (ids == null) return;
    final interval = int.tryParse(_intervalCtrl.text.trim());
    if (interval == null || interval < 1 || interval > _maxInterval) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: ids.writeConfig,
        notifyMsgId: ids.writeNotify,
        data: {
          'mac': widget.beaconMac,
          'adv_interval': interval,
          'tx_power': _protocolTxPower,
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Advertisement parameters',
      showSave: true,
      onSave: _save,
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: Column(
              children: [
                SettingsNavRow(
                  title: 'Tx Power',
                  trailing: _txPowerLabels[_txPowerUiIndex],
                  onTap: _pickTxPower,
                ),
                const SettingsDivider(),
                SettingsWideTextField(
                  controller: _intervalCtrl,
                  label: 'Adv interval',
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BeaconRemoteReminderPage extends StatefulWidget {
  const BeaconRemoteReminderPage({
    super.key,
    required this.device,
    required this.beaconMac,
    required this.productType,
  });

  final GatewayDevice device;
  final String beaconMac;
  final BeaconProductType productType;

  @override
  State<BeaconRemoteReminderPage> createState() =>
      _BeaconRemoteReminderPageState();
}

class _BeaconRemoteReminderPageState extends State<BeaconRemoteReminderPage>
    with MqttDetailPageMixin<BeaconRemoteReminderPage> {
  @override
  GatewayDevice get device => widget.device;

  static const _ledColors = ['Green', 'Blue', 'Red'];

  final _ledTimeCtrl = TextEditingController(text: '3');
  final _ledIntervalCtrl = TextEditingController(text: '1');
  final _buzzerTimeCtrl = TextEditingController(text: '3');
  final _buzzerIntervalCtrl = TextEditingController(text: '1');
  final _vibrationTimeCtrl = TextEditingController(text: '3');
  final _vibrationIntervalCtrl = TextEditingController(text: '1');
  int _ledColorIndex = 0;

  @override
  void dispose() {
    _ledTimeCtrl.dispose();
    _ledIntervalCtrl.dispose();
    _buzzerTimeCtrl.dispose();
    _buzzerIntervalCtrl.dispose();
    _vibrationTimeCtrl.dispose();
    _vibrationIntervalCtrl.dispose();
    super.dispose();
  }

  RemoteReminderConfig? get _config => widget.productType.remoteReminderConfig;

  bool get _needsLedColor =>
      widget.productType == BeaconProductType.bxpT ||
      widget.productType == BeaconProductType.bxpS;

  /// Android BXPTRemoteReminder: T LED time raw; S LED time×10; interval×100.
  Map<String, dynamic> _ledPayload(int flashTime, int flashInterval) {
    final data = <String, dynamic>{
      'mac': widget.beaconMac,
      'flash_time': flashTime,
      'flash_interval': flashInterval,
    };
    if (_needsLedColor) {
      data['color'] = _ledColors[_ledColorIndex].toLowerCase();
      if (widget.productType == BeaconProductType.bxpS) {
        data['flash_time'] = flashTime * 10;
      }
      data['flash_interval'] = flashInterval * 100;
    }
    return data;
  }

  /// Android BXP-S buzzer: time×10, interval×100.
  Map<String, dynamic> _buzzerPayload(int ringTime, int ringInterval) {
    final data = <String, dynamic>{
      'mac': widget.beaconMac,
      'ring_time': ringTime,
      'ring_interval': ringInterval,
    };
    if (widget.productType == BeaconProductType.bxpS) {
      data['ring_time'] = ringTime * 10;
      data['ring_interval'] = ringInterval * 100;
    }
    return data;
  }

  Future<void> _sendLed() async {
    final config = _config;
    if (config == null) return;
    final flashTime = int.tryParse(_ledTimeCtrl.text.trim()) ?? 3;
    final flashInterval = int.tryParse(_ledIntervalCtrl.text.trim()) ?? 1;
    await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: config.ledConfig,
        notifyMsgId: config.ledNotify,
        data: _ledPayload(flashTime, flashInterval),
      ),
    );
  }

  Future<void> _sendBuzzer() async {
    final config = _config;
    if (config?.buzzerConfig == null || config?.buzzerNotify == null) return;
    final ringTime = int.tryParse(_buzzerTimeCtrl.text.trim()) ?? 3;
    final ringInterval = int.tryParse(_buzzerIntervalCtrl.text.trim()) ?? 1;
    await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: config!.buzzerConfig!,
        notifyMsgId: config.buzzerNotify!,
        data: _buzzerPayload(ringTime, ringInterval),
      ),
    );
  }

  Future<void> _sendVibration() async {
    final config = _config;
    if (config?.vibrationConfig == null || config?.vibrationNotify == null) {
      return;
    }
    await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: config!.vibrationConfig!,
        notifyMsgId: config.vibrationNotify!,
        data: {
          'mac': widget.beaconMac,
          'shake_time': int.tryParse(_vibrationTimeCtrl.text.trim()) ?? 3,
          'shake_interval':
              int.tryParse(_vibrationIntervalCtrl.text.trim()) ?? 1,
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = _config;
    if (config == null) {
      return const DetailScaffold(
        title: 'Remote reminder',
        body: Center(child: Text('Not supported')),
      );
    }
    return DetailScaffold(
      title: 'Remote reminder',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: Column(
              children: [
                if (_needsLedColor) ...[
                  SettingsNavRow(
                    title: 'LED color',
                    trailing: _ledColors[_ledColorIndex],
                    onTap: () async {
                      final picked = await showBottomPicker(
                        context: context,
                        options: _ledColors,
                        selectedIndex: _ledColorIndex,
                      );
                      if (picked != null) {
                        setState(() => _ledColorIndex = picked);
                      }
                    },
                  ),
                  const SettingsDivider(),
                ],
                SettingsWideTextField(
                  controller: _ledTimeCtrl,
                  label: 'LED flashing time (s)',
                  keyboardType: TextInputType.number,
                ),
                const SettingsDivider(),
                SettingsWideTextField(
                  controller: _ledIntervalCtrl,
                  label: 'LED flashing interval (s)',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 8),
                BlueValueButton(text: 'LED', onTap: _sendLed),
              ],
            ),
          ),
          if (config.buzzerConfig != null) ...[
            SettingsCard(
              child: Column(
                children: [
                  SettingsWideTextField(
                    controller: _buzzerTimeCtrl,
                    label: 'Buzzer ringing time (s)',
                    keyboardType: TextInputType.number,
                  ),
                  const SettingsDivider(),
                  SettingsWideTextField(
                    controller: _buzzerIntervalCtrl,
                    label: 'Buzzer ringing interval (s)',
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 8),
                  BlueValueButton(text: 'Buzzer', onTap: _sendBuzzer),
                ],
              ),
            ),
          ],
          if (config.vibrationConfig != null) ...[
            SettingsCard(
              child: Column(
                children: [
                  SettingsWideTextField(
                    controller: _vibrationTimeCtrl,
                    label: 'Vibration time (s)',
                    keyboardType: TextInputType.number,
                  ),
                  const SettingsDivider(),
                  SettingsWideTextField(
                    controller: _vibrationIntervalCtrl,
                    label: 'Vibration interval (s)',
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 8),
                  BlueValueButton(text: 'Vibration', onTap: _sendVibration),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class BeaconStreamDataPage extends StatefulWidget {
  const BeaconStreamDataPage({
    super.key,
    required this.device,
    required this.beaconMac,
    required this.title,
    required this.enableConfig,
    required this.enableNotify,
    required this.dataNotify,
    this.formatRow,
    this.formatRows,
  });

  final GatewayDevice device;
  final String beaconMac;
  final String title;
  final int enableConfig;
  final int enableNotify;
  final int dataNotify;
  final String Function(Map<String, dynamic> data)? formatRow;
  /// When one notify carries many samples (e.g. TH `history` array).
  final List<String> Function(Map<String, dynamic> data)? formatRows;

  @override
  State<BeaconStreamDataPage> createState() => _BeaconStreamDataPageState();
}

class _BeaconStreamDataPageState extends State<BeaconStreamDataPage>
    with MqttDetailPageMixin<BeaconStreamDataPage> {
  @override
  GatewayDevice get device => widget.device;

  bool _syncing = false;
  final _rows = <String>[];
  StreamSubscription<MqttIncomingMessage>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = controller.mqttMessages.listen(_onMessage);
  }

  @override
  void dispose() {
    if (_syncing) _setSync(false);
    _sub?.cancel();
    super.dispose();
  }

  void _onMessage(MqttIncomingMessage message) {
    if (message.mac.toLowerCase() != device.mac.toLowerCase()) return;
    if (message.msgId != widget.dataNotify) return;
    final rows = widget.formatRows?.call(message.data) ??
        [
          widget.formatRow?.call(message.data) ??
              message.data.entries
                  .map((e) => '${e.key}:${e.value}')
                  .join('  '),
        ];
    if (rows.isEmpty) return;
    setState(() {
      for (final text in rows) {
        _rows.insert(0, text);
      }
      while (_rows.length > 200) {
        _rows.removeLast();
      }
    });
  }

  Future<void> _setSync(bool enable) async {
    final ok = await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: widget.enableConfig,
        notifyMsgId: widget.enableNotify,
        data: {'mac': widget.beaconMac, 'switch_value': enable ? 1 : 0},
      ),
    );
    if (!mounted || !ok) return;
    setState(() {
      _syncing = enable;
      if (enable) _rows.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: widget.title,
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: BlueValueButton(
              text: _syncing ? 'Stop' : 'Sync',
              onTap: () => _setSync(!_syncing),
            ),
          ),
          ..._rows.map(
            (row) => SettingsCard(
              margin: const EdgeInsets.only(bottom: 6),
              child: Text(row),
            ),
          ),
        ],
      ),
    );
  }
}

class BeaconThSampleRatePage extends StatefulWidget {
  const BeaconThSampleRatePage({
    super.key,
    required this.device,
    required this.beaconMac,
    required this.productType,
  });

  final GatewayDevice device;
  final String beaconMac;
  final BeaconProductType productType;

  @override
  State<BeaconThSampleRatePage> createState() => _BeaconThSampleRatePageState();
}

class _BeaconThSampleRatePageState extends State<BeaconThSampleRatePage>
    with MqttDetailPageMixin<BeaconThSampleRatePage> {
  @override
  GatewayDevice get device => widget.device;

  final _rateCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _rateCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final ids = widget.productType.thSampleRateMsgIds;
    if (ids == null) return;
    await loadWithFeedback(() async {
      final response = await runMqttTask(
        context,
        () => beaconNotifyRequest(
          device: device,
          api: api,
          configMsgId: ids.readConfig,
          notifyMsgId: ids.readNotify,
          data: {'mac': widget.beaconMac},
        ),
      );
      if (!mounted || response == null) return;
      _rateCtrl.text = readInt(response.data['sampling_rate']).toString();
    });
  }

  Future<void> _save() async {
    final rate = int.tryParse(_rateCtrl.text.trim());
    if (rate == null || rate < 1 || rate > 65535) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    final ids = widget.productType.thSampleRateMsgIds;
    if (ids == null) return;
    await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: ids.writeConfig,
        notifyMsgId: ids.writeNotify,
        data: {'mac': widget.beaconMac, 'sampling_rate': rate},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'TH sample rate',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: Column(
              children: [
                SettingsWideTextField(
                  controller: _rateCtrl,
                  label: 'Sample rate (1-65535)',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 8),
                BlueValueButton(text: 'Save', onTap: _save),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BeaconPirParamsPage extends StatefulWidget {
  const BeaconPirParamsPage({
    super.key,
    required this.device,
    required this.beaconMac,
  });

  final GatewayDevice device;
  final String beaconMac;

  @override
  State<BeaconPirParamsPage> createState() => _BeaconPirParamsPageState();
}

class _BeaconPirParamsPageState extends State<BeaconPirParamsPage>
    with MqttDetailPageMixin<BeaconPirParamsPage> {
  @override
  GatewayDevice get device => widget.device;

  int _sensitivity = 0;
  int _delay = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    final type = BeaconProductType.pir;
    final ids = type.pirParamsMsgIds!;
    await loadWithFeedback(() async {
      final sens = await runMqttTask(
        context,
        () => beaconNotifyRequest(
          device: device,
          api: api,
          configMsgId: ids.readConfig,
          notifyMsgId: ids.readNotify,
          data: {'mac': widget.beaconMac},
        ),
      );
      if (!mounted) return;
      final delay = await runMqttTask(
        context,
        () => beaconNotifyRequest(
          device: device,
          api: api,
          configMsgId: type.pirDelayReadConfig!,
          notifyMsgId: type.pirDelayReadNotify!,
          data: {'mac': widget.beaconMac},
        ),
      );
      if (!mounted) return;
      setState(() {
        if (sens != null) {
          _sensitivity = readInt(sens.data['sensitivity']);
        }
        if (delay != null) {
          _delay = readInt(delay.data['delay_status']);
        }
      });
    });
  }

  Future<void> _save() async {
    final type = BeaconProductType.pir;
    final ids = type.pirParamsMsgIds!;
    final sensOk = await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: ids.writeConfig,
        notifyMsgId: ids.writeNotify,
        data: {'mac': widget.beaconMac, 'sensitivity': _sensitivity},
      ),
    );
    if (!mounted || !sensOk) return;
    await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: type.pirDelayWriteConfig!,
        notifyMsgId: type.pirDelayWriteNotify!,
        data: {'mac': widget.beaconMac, 'delay_status': _delay},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'PIR sensor parameters',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: Column(
              children: [
                SettingsNavRow(
                  title: 'Sensitivity',
                  trailing: pirSensitivityLabels[
                      _sensitivity.clamp(0, pirSensitivityLabels.length - 1)],
                  onTap: () async {
                    final picked = await showBottomPicker(
                      context: context,
                      options: pirSensitivityLabels,
                      selectedIndex: _sensitivity,
                    );
                    if (picked != null) setState(() => _sensitivity = picked);
                  },
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'Delay',
                  trailing:
                      pirDelayLabels[_delay.clamp(0, pirDelayLabels.length - 1)],
                  onTap: () async {
                    final picked = await showBottomPicker(
                      context: context,
                      options: pirDelayLabels,
                      selectedIndex: _delay,
                    );
                    if (picked != null) setState(() => _delay = picked);
                  },
                ),
                const SizedBox(height: 8),
                BlueValueButton(text: 'Save', onTap: _save),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BeaconTofParamsPage extends StatefulWidget {
  const BeaconTofParamsPage({
    super.key,
    required this.device,
    required this.beaconMac,
  });

  final GatewayDevice device;
  final String beaconMac;

  @override
  State<BeaconTofParamsPage> createState() => _BeaconTofParamsPageState();
}

class _BeaconTofParamsPageState extends State<BeaconTofParamsPage>
    with MqttDetailPageMixin<BeaconTofParamsPage> {
  @override
  GatewayDevice get device => widget.device;

  final _intervalCtrl = TextEditingController();
  final _countCtrl = TextEditingController();
  final _timeCtrl = TextEditingController();
  int _rangeMode = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _intervalCtrl.dispose();
    _countCtrl.dispose();
    _timeCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final type = BeaconProductType.tof;
    final ids = type.tofParamsMsgIds!;
    await loadWithFeedback(() async {
      final params = await runMqttTask(
        context,
        () => beaconNotifyRequest(
          device: device,
          api: api,
          configMsgId: ids.readConfig,
          notifyMsgId: ids.readNotify,
          data: {'mac': widget.beaconMac},
        ),
      );
      if (!mounted) return;
      final range = await runMqttTask(
        context,
        () => beaconNotifyRequest(
          device: device,
          api: api,
          configMsgId: type.tofRangeReadConfig!,
          notifyMsgId: type.tofRangeReadNotify!,
          data: {'mac': widget.beaconMac},
        ),
      );
      if (!mounted) return;
      if (params != null) {
        _intervalCtrl.text = readInt(params.data['interval']).toString();
        _countCtrl.text = readInt(params.data['count']).toString();
        _timeCtrl.text = readInt(params.data['time']).toString();
      }
      if (range != null) {
        // Android UI index = mode - 1
        setState(() => _rangeMode = (readInt(range.data['mode']) - 1).clamp(0, 1));
      }
    });
  }

  Future<void> _save() async {
    final type = BeaconProductType.tof;
    final ids = type.tofParamsMsgIds!;
    final interval = int.tryParse(_intervalCtrl.text.trim());
    final count = int.tryParse(_countCtrl.text.trim());
    final time = int.tryParse(_timeCtrl.text.trim());
    if (interval == null || count == null || time == null) {
      showDetailSnack(context, 'Para Error');
      return;
    }
    final paramsOk = await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: ids.writeConfig,
        notifyMsgId: ids.writeNotify,
        data: {
          'mac': widget.beaconMac,
          'interval': interval,
          'count': count,
          'time': time,
        },
      ),
    );
    if (!mounted || !paramsOk) return;
    await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: type.tofRangeWriteConfig!,
        notifyMsgId: type.tofRangeWriteNotify!,
        data: {'mac': widget.beaconMac, 'mode': _rangeMode + 1},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'TOF sensor parameters',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: Column(
              children: [
                SettingsWideTextField(
                  controller: _intervalCtrl,
                  label: 'Sample interval',
                  keyboardType: TextInputType.number,
                ),
                const SettingsDivider(),
                SettingsWideTextField(
                  controller: _countCtrl,
                  label: 'Sample count',
                  keyboardType: TextInputType.number,
                ),
                const SettingsDivider(),
                SettingsWideTextField(
                  controller: _timeCtrl,
                  label: 'Sample time',
                  keyboardType: TextInputType.number,
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'Range mode',
                  trailing: tofRangeModeLabels[
                      _rangeMode.clamp(0, tofRangeModeLabels.length - 1)],
                  onTap: () async {
                    final picked = await showBottomPicker(
                      context: context,
                      options: tofRangeModeLabels,
                      selectedIndex: _rangeMode,
                    );
                    if (picked != null) setState(() => _rangeMode = picked);
                  },
                ),
                const SizedBox(height: 8),
                BlueValueButton(text: 'Save', onTap: _save),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Read + Clear count page (Hall / Motion), aligned with Android
/// BXPSHallEventGW3Activity / BXPTMotionEventGW3Activity.
class BeaconCountEventPage extends StatefulWidget {
  const BeaconCountEventPage({
    super.key,
    required this.device,
    required this.beaconMac,
    required this.title,
    required this.countLabel,
    required this.readConfig,
    required this.readNotify,
    required this.clearConfig,
    required this.clearNotify,
  });

  final GatewayDevice device;
  final String beaconMac;
  final String title;
  final String countLabel;
  final int readConfig;
  final int readNotify;
  final int clearConfig;
  final int clearNotify;

  @override
  State<BeaconCountEventPage> createState() => _BeaconCountEventPageState();
}

class _BeaconCountEventPageState extends State<BeaconCountEventPage>
    with MqttDetailPageMixin<BeaconCountEventPage> {
  @override
  GatewayDevice get device => widget.device;

  int _count = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    await loadWithFeedback(() async {
      final response = await runMqttTask(
        context,
        () => beaconNotifyRequest(
          device: device,
          api: api,
          configMsgId: widget.readConfig,
          notifyMsgId: widget.readNotify,
          data: {'mac': widget.beaconMac},
        ),
      );
      if (!mounted || response == null) return;
      setState(() => _count = readInt(response.data['count']));
    });
  }

  Future<void> _clear() async {
    final ok = await saveWithFeedback(
      () => beaconNotifyConfig(
        device: device,
        api: api,
        configMsgId: widget.clearConfig,
        notifyMsgId: widget.clearNotify,
        data: {'mac': widget.beaconMac},
      ),
    );
    if (!mounted || !ok) return;
    setState(() => _count = 0);
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: widget.title,
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            child: beaconCountClearRow(
              label: widget.countLabel,
              value: '$_count',
              onClear: _clear,
            ),
          ),
        ],
      ),
    );
  }
}
