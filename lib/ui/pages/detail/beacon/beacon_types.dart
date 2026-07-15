import '../../../../mqtt/mqtt_msg_id.dart';

enum BeaconProductType {
  other('Other', MqttMsgId.CONFIG_MSG_ID_BLE_OTHER_CONNECT, MqttMsgId.NOTIFY_MSG_ID_BLE_OTHER_CONNECT_RESULT),
  bxpBD('BXP-B-D', MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_D_CONNECT, MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_D_CONNECT_RESULT),
  bxpBCR('BXP-B-CR', MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_CR_CONNECT, MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_CONNECT_RESULT),
  bxpC('BXP-C', MqttMsgId.CONFIG_MSG_ID_BLE_BXP_C_CONNECT, MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_C_CONNECT_RESULT),
  bxpD('BXP-D', MqttMsgId.CONFIG_MSG_ID_BLE_BXP_D_CONNECT, MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_D_CONNECT_RESULT),
  bxpT('BXP-T', MqttMsgId.CONFIG_MSG_ID_BLE_BXP_T_CONNECT, MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_T_CONNECT_RESULT),
  bxpS('BXP-S', MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_CONNECT, MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_CONNECT_RESULT),
  pir('PIR', MqttMsgId.CONFIG_MSG_ID_BLE_MK_PIR_CONNECT, MqttMsgId.NOTIFY_MSG_ID_BLE_MK_PIR_CONNECT_RESULT),
  tof('TOF', MqttMsgId.CONFIG_MSG_ID_BLE_MK_TOF_CONNECT, MqttMsgId.NOTIFY_MSG_ID_BLE_MK_TOF_CONNECT_RESULT);

  const BeaconProductType(this.label, this.connectMsgId, this.connectResultMsgId);

  final String label;
  final int connectMsgId;
  final int connectResultMsgId;

  static const selectableTypes = [
    BeaconProductType.other,
    BeaconProductType.bxpBD,
    BeaconProductType.bxpBCR,
    BeaconProductType.bxpC,
    BeaconProductType.bxpD,
    BeaconProductType.bxpT,
    BeaconProductType.bxpS,
    BeaconProductType.pir,
    BeaconProductType.tof,
  ];

  static BeaconProductType? fromTypeCode(int typeCode) {
    switch (typeCode) {
      case 7:
        return BeaconProductType.bxpBD;
      case 9:
        return BeaconProductType.pir;
      case 10:
        return BeaconProductType.other;
      case 11:
        return BeaconProductType.tof;
      default:
        return null;
    }
  }

  /// Beacon type for DFU batch (1205), aligned with Android BeaconTypeDialog /
  /// BeaconDFUKgw3v2Activity (BXP-S = 6, etc.).
  int get dfuBeaconType {
    switch (this) {
      case BeaconProductType.other:
        return 0;
      case BeaconProductType.bxpBD:
        return 1;
      case BeaconProductType.bxpBCR:
        return 2;
      case BeaconProductType.bxpC:
        return 3;
      case BeaconProductType.bxpD:
        return 4;
      case BeaconProductType.bxpT:
        return 5;
      case BeaconProductType.bxpS:
        return 6;
      case BeaconProductType.pir:
        return 7;
      case BeaconProductType.tof:
        return 8;
    }
  }

  int? get infoNotifyMsgId {
    switch (this) {
      case BeaconProductType.other:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_OTHER_INFO;
      case BeaconProductType.bxpBD:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_D_INFO;
      case BeaconProductType.bxpBCR:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_INFO;
      case BeaconProductType.bxpC:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_C_INFO;
      case BeaconProductType.bxpD:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_D_INFO;
      case BeaconProductType.bxpT:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_T_INFO;
      case BeaconProductType.bxpS:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_INFO;
      case BeaconProductType.pir:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_MK_PIR_INFO;
      case BeaconProductType.tof:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_MK_TOF_INFO;
    }
  }

  int get powerOffMsgId {
    switch (this) {
      case BeaconProductType.bxpBD:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_D_POWER_OFF;
      case BeaconProductType.bxpBCR:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_CR_POWER_OFF;
      case BeaconProductType.bxpC:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_C_POWER_OFF;
      case BeaconProductType.bxpD:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_D_POWER_OFF;
      case BeaconProductType.bxpT:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_T_POWER_OFF;
      case BeaconProductType.bxpS:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_POWER_OFF;
      case BeaconProductType.pir:
        return MqttMsgId.CONFIG_MSG_ID_BLE_MK_PIR_POWER_OFF;
      case BeaconProductType.tof:
        return MqttMsgId.CONFIG_MSG_ID_BLE_MK_TOF_POWER_OFF;
      case BeaconProductType.other:
        return 0;
    }
  }
}

class BeaconInfo {
  BeaconInfo({required this.mac, Map<String, dynamic>? fields})
      : fields = fields ?? <String, dynamic>{};

  final String mac;
  final Map<String, dynamic> fields;

  factory BeaconInfo.fromData(Map<String, dynamic> data) {
    final mac = (data['mac'] as String? ?? '').toLowerCase();
    return BeaconInfo(mac: mac, fields: Map<String, dynamic>.from(data));
  }

  /// Merge status read fields into existing connect/info fields.
  /// Keeps product/firmware/hw/sw etc. that status payload does not carry.
  BeaconInfo mergeStatus(Map<String, dynamic> status) {
    final merged = Map<String, dynamic>.from(fields);
    const statusKeys = <String>{
      'battery_v',
      'battery_level',
      'single_alarm_num',
      'double_alarm_num',
      'long_alarm_num',
      'alarm_status',
      'sensor_status',
      'run_time',
      'result_code',
      'result_msg',
    };
    for (final key in statusKeys) {
      if (status.containsKey(key)) {
        merged[key] = status[key];
      }
    }
    final statusMac = (status['mac'] as String? ?? '').toLowerCase();
    return BeaconInfo(
      mac: statusMac.isNotEmpty ? statusMac : mac,
      fields: merged,
    );
  }

  /// Firmware major after leading "V", e.g. V2.x → 2. Matches Android substring(1, 2).
  int get firmwareMajorDigit {
    if (firmwareVersion.length < 2) return 0;
    return int.tryParse(firmwareVersion.substring(1, 2)) ?? 0;
  }

  /// Android BXP-B-D / B-CR: firmware > V1 shows voltage/level + battery adv mode.
  bool get supportsBatteryAdvMode => firmwareMajorDigit > 1;

  String get productModel => fields['product_model']?.toString() ?? '';
  String get companyName => fields['company_name']?.toString() ?? '';
  String get firmwareVersion => fields['firmware_version']?.toString() ?? '';
  String get hardwareVersion => fields['hardware_version']?.toString() ?? '';
  String get softwareVersion => fields['software_version']?.toString() ?? '';
  int get batteryMv => BeaconInfo.readIntField(fields['battery_v']);
  int get batteryLevel => BeaconInfo.readIntField(fields['battery_level']);
  int get singleAlarmNum => BeaconInfo.readIntField(fields['single_alarm_num']);
  int get doubleAlarmNum => BeaconInfo.readIntField(fields['double_alarm_num']);
  int get longAlarmNum => BeaconInfo.readIntField(fields['long_alarm_num']);
  int get alarmStatus => BeaconInfo.readIntField(fields['alarm_status']) & 0x0F;
  int get sensorStatus => BeaconInfo.readIntField(fields['sensor_status']);
  int get runTime => BeaconInfo.readIntField(fields['run_time']);
  int get beaconType => BeaconInfo.readIntField(fields['type']);
  int get resultCode => BeaconInfo.readIntField(fields['result_code']);
  String get resultMsg => fields['result_msg']?.toString() ?? '';

  String get alarmStatusText {
    if (alarmStatus == 0) return 'Not triggered';
    final modes = <String>[];
    if ((alarmStatus & 0x01) == 0x01) modes.add('1');
    if ((alarmStatus & 0x02) == 0x02) modes.add('2');
    if ((alarmStatus & 0x04) == 0x04) modes.add('3');
    if ((alarmStatus & 0x08) == 0x08) modes.add('4');
    return 'Mode ${modes.join('&')} triggered';
  }

  String get sensorStateText {
    final acc = (sensorStatus & 0x01) == 1;
    final th = (sensorStatus >> 1 & 0x01) == 1;
    final light = (sensorStatus >> 2 & 0x01) == 1;
    final pir = (sensorStatus >> 3 & 0x01) == 1;
    final tof = (sensorStatus >> 4 & 0x01) == 1;
    final parts = <String>[];
    if (acc) parts.add('ACC');
    if (th) parts.add('TH');
    if (light) parts.add('Light');
    if (pir) parts.add('PIR');
    if (tof) parts.add('TOF');
    return parts.isEmpty ? '-' : parts.join('&');
  }

  static int readIntField(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class OtherDeviceInfo {
  OtherDeviceInfo({
    required this.mac,
    required this.services,
    this.resultCode = 0,
    this.resultMsg = '',
  });

  final String mac;
  final List<BleServiceInfo> services;
  final int resultCode;
  final String resultMsg;

  factory OtherDeviceInfo.fromData(Map<String, dynamic> data) {
    final mac = (data['mac'] as String? ?? '').toLowerCase();
    final services = <BleServiceInfo>[];
    final serviceArray = data['service_array'];
    if (serviceArray is List) {
      for (final item in serviceArray) {
        if (item is Map) {
          services.add(
            BleServiceInfo.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          );
        }
      }
    }
    return OtherDeviceInfo(
      mac: mac,
      services: services,
      resultCode: BeaconInfo.readIntField(data['result_code']),
      resultMsg: data['result_msg']?.toString() ?? '',
    );
  }
}

class BleServiceInfo {
  BleServiceInfo({required this.serviceUuid, required this.characteristics});

  final String serviceUuid;
  final List<BleCharacteristicInfo> characteristics;

  factory BleServiceInfo.fromJson(Map<String, dynamic> json) {
    final chars = <BleCharacteristicInfo>[];
    final charArray = json['char_array'];
    if (charArray is List) {
      for (final item in charArray) {
        if (item is Map) {
          chars.add(
            BleCharacteristicInfo.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          );
        }
      }
    }
    return BleServiceInfo(
      serviceUuid: json['service_uuid']?.toString() ?? '',
      characteristics: chars,
    );
  }
}

class BleCharacteristicInfo {
  BleCharacteristicInfo({
    required this.charUuid,
    required this.properties,
    required this.notifyStatus,
  });

  final String charUuid;
  final int properties;
  final int notifyStatus;

  factory BleCharacteristicInfo.fromJson(Map<String, dynamic> json) {
    return BleCharacteristicInfo(
      charUuid: json['char_uuid']?.toString() ?? '',
      properties: _readInt(json['properties']),
      notifyStatus: _readInt(json['notify_status']),
    );
  }

  static int _readInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
