import '../../../../mqtt/mqtt_msg_id.dart';
import 'beacon_types.dart';

/// Android beacon type codes passed to shared activities (BXPAccGW3Activity etc.).
extension BeaconProductTypeConfig on BeaconProductType {
  int get androidType {
    switch (this) {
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
      case BeaconProductType.other:
        return 0;
    }
  }

  int? get accEnableConfig {
    switch (this) {
      case BeaconProductType.bxpBD:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_D_ACC_REALTIME_ENABLE;
      case BeaconProductType.bxpBCR:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_CR_ACC_ENABLE;
      case BeaconProductType.bxpC:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_C_ACC_REALTIME_ENABLE;
      case BeaconProductType.bxpD:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_D_ACC_REALTIME_ENABLE;
      case BeaconProductType.bxpT:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_T_ACC_REALTIME_ENABLE;
      case BeaconProductType.bxpS:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_ACC_REALTIME_ENABLE;
      case BeaconProductType.tof:
        return MqttMsgId.CONFIG_MSG_ID_BLE_MK_TOF_ACC_REALTIME_ENABLE;
      default:
        return null;
    }
  }

  int? get accEnableNotify {
    switch (this) {
      case BeaconProductType.bxpBD:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_D_ACC_REALTIME_ENABLE;
      case BeaconProductType.bxpBCR:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_ACC_ENABLE;
      case BeaconProductType.bxpC:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_C_ACC_REALTIME_ENABLE;
      case BeaconProductType.bxpD:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_D_ACC_REALTIME_ENABLE;
      case BeaconProductType.bxpT:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_T_ACC_REALTIME_ENABLE;
      case BeaconProductType.bxpS:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_ACC_REALTIME_ENABLE;
      case BeaconProductType.tof:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_MK_TOF_ACC_REALTIME_ENABLE;
      default:
        return null;
    }
  }

  int? get accDataNotify {
    switch (this) {
      case BeaconProductType.bxpBD:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_D_ACC_REALTIME_DATA;
      case BeaconProductType.bxpBCR:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_ACC_DATA;
      case BeaconProductType.bxpC:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_C_ACC_REALTIME_DATA;
      case BeaconProductType.bxpD:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_D_ACC_REALTIME_DATA;
      case BeaconProductType.bxpT:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_T_ACC_REALTIME_DATA;
      case BeaconProductType.bxpS:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_ACC_REALTIME_DATA;
      case BeaconProductType.tof:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_MK_TOF_ACC_REALTIME_DATA;
      default:
        return null;
    }
  }

  ({int readConfig, int readNotify, int writeConfig, int writeNotify})?
      get accParamsMsgIds {
    switch (this) {
      case BeaconProductType.bxpD:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_D_ACC_PARAMS_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_D_ACC_PARAMS_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_D_ACC_PARAMS_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_D_ACC_PARAMS_WRITE,
        );
      case BeaconProductType.bxpT:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_T_ACC_PARAMS_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_T_ACC_PARAMS_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_T_ACC_PARAMS_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_T_ACC_PARAMS_WRITE,
        );
      default:
        return null;
    }
  }

  ({int readConfig, int readNotify, int writeConfig, int writeNotify})?
      get advParamsMsgIds {
    switch (this) {
      case BeaconProductType.bxpBD:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_D_ADV_PARAMS_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_D_ADV_PARAMS_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_D_ADV_PARAMS_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_D_ADV_PARAMS_WRITE,
        );
      case BeaconProductType.bxpBCR:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_CR_ADV_PARAMS_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_ADV_PARAMS_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_CR_ADV_PARAMS_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_ADV_PARAMS_WRITE,
        );
      case BeaconProductType.bxpC:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_C_ADV_PARAMS_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_C_ADV_PARAMS_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_C_ADV_PARAMS_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_C_ADV_PARAMS_WRITE,
        );
      case BeaconProductType.bxpD:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_D_ADV_PARAMS_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_D_ADV_PARAMS_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_D_ADV_PARAMS_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_D_ADV_PARAMS_WRITE,
        );
      case BeaconProductType.bxpT:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_T_ADV_PARAMS_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_T_ADV_PARAMS_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_T_ADV_PARAMS_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_T_ADV_PARAMS_WRITE,
        );
      case BeaconProductType.bxpS:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_ADV_PARAMS_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_ADV_PARAMS_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_ADV_PARAMS_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_ADV_PARAMS_WRITE,
        );
      case BeaconProductType.pir:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_MK_PIR_ADV_PARAMS_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_MK_PIR_ADV_PARAMS_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_MK_PIR_ADV_PARAMS_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_MK_PIR_ADV_PARAMS_WRITE,
        );
      case BeaconProductType.tof:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_MK_TOF_ADV_PARAMS_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_MK_TOF_ADV_PARAMS_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_MK_TOF_ADV_PARAMS_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_MK_TOF_ADV_PARAMS_WRITE,
        );
      default:
        return null;
    }
  }

  int get powerOffNotify {
    switch (this) {
      case BeaconProductType.bxpBD:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_D_POWER_OFF;
      case BeaconProductType.bxpBCR:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_POWER_OFF;
      case BeaconProductType.bxpC:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_C_POWER_OFF;
      case BeaconProductType.bxpD:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_D_POWER_OFF;
      case BeaconProductType.bxpT:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_T_POWER_OFF;
      case BeaconProductType.bxpS:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_POWER_OFF;
      case BeaconProductType.pir:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_MK_PIR_POWER_OFF;
      case BeaconProductType.tof:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_MK_TOF_POWER_OFF;
      case BeaconProductType.other:
        return 0;
    }
  }

  int? get statusConfig {
    switch (this) {
      case BeaconProductType.bxpBD:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_D_STATUS;
      case BeaconProductType.bxpBCR:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_CR_STATUS;
      case BeaconProductType.bxpC:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_C_STATUS;
      case BeaconProductType.bxpD:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_D_STATUS;
      case BeaconProductType.bxpT:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_T_STATUS;
      case BeaconProductType.bxpS:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_STATUS;
      case BeaconProductType.pir:
        return MqttMsgId.CONFIG_MSG_ID_BLE_MK_PIR_STATUS;
      case BeaconProductType.tof:
        return MqttMsgId.CONFIG_MSG_ID_BLE_MK_TOF_STATUS;
      default:
        return null;
    }
  }

  int? get statusNotify {
    switch (this) {
      case BeaconProductType.bxpBD:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_D_STATUS;
      case BeaconProductType.bxpBCR:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_STATUS;
      case BeaconProductType.bxpC:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_C_STATUS;
      case BeaconProductType.bxpD:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_D_STATUS;
      case BeaconProductType.bxpT:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_T_STATUS;
      case BeaconProductType.bxpS:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_STATUS;
      case BeaconProductType.pir:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_MK_PIR_STATUS;
      case BeaconProductType.tof:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_MK_TOF_STATUS;
      default:
        return null;
    }
  }

  int? get dismissAlarmConfig {
    switch (this) {
      case BeaconProductType.bxpBD:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_BUTTON_DISMISS_ALARM;
      case BeaconProductType.bxpBCR:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_CR_DISMISS_ALARM;
      default:
        return null;
    }
  }

  int? get clearPressEventConfig {
    switch (this) {
      case BeaconProductType.bxpBD:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_D_CLEAR_PRESS_EVENT;
      case BeaconProductType.bxpBCR:
        return MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_CR_CLEAR_PRESS_EVENT;
      default:
        return null;
    }
  }

  int? get clearPressEventNotify {
    switch (this) {
      case BeaconProductType.bxpBD:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_D_CLEAR_PRESS_EVENT;
      case BeaconProductType.bxpBCR:
        return MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_CLEAR_PRESS_EVENT;
      default:
        return null;
    }
  }

  ({int readConfig, int readNotify, int writeConfig, int writeNotify})?
      get batteryModeMsgIds {
    switch (this) {
      case BeaconProductType.bxpBD:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_D_BATTERY_MODE_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_D_BATTERY_MODE_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_D_BATTERY_MODE_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_D_BATTERY_MODE_WRITE,
        );
      case BeaconProductType.bxpBCR:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_CR_BATTERY_MODE_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_BATTERY_MODE_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_CR_BATTERY_MODE_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_BATTERY_MODE_WRITE,
        );
      case BeaconProductType.bxpS:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_BATTERY_MODE_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_BATTERY_MODE_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_BATTERY_MODE_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_BATTERY_MODE_WRITE,
        );
      default:
        return null;
    }
  }

  ({int readConfig, int readNotify, int writeConfig, int writeNotify})?
      get thSampleRateMsgIds {
    switch (this) {
      case BeaconProductType.bxpC:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_C_TH_SAMPLE_RATE_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_C_TH_SAMPLE_RATE_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_C_TH_SAMPLE_RATE_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_C_TH_SAMPLE_RATE_WRITE,
        );
      case BeaconProductType.bxpS:
        return (
          readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_TH_SAMPLE_RATE_READ,
          readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_TH_SAMPLE_RATE_READ,
          writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_TH_SAMPLE_RATE_WRITE,
          writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_TH_SAMPLE_RATE_WRITE,
        );
      default:
        return null;
    }
  }

  ({int enableConfig, int enableNotify, int? dataNotify})? get thRealtimeMsgIds {
    switch (this) {
      case BeaconProductType.bxpC:
        return (
          enableConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_C_TH_REALTIME_ENABLE,
          enableNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_C_TH_REALTIME_ENABLE,
          dataNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_C_TH_REALTIME_DATA,
        );
      case BeaconProductType.bxpS:
        return (
          enableConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_TH_REALTIME_ENABLE,
          enableNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_TH_REALTIME_ENABLE,
          dataNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_TH_REALTIME_DATA,
        );
      default:
        return null;
    }
  }

  ({int enableConfig, int enableNotify, int? dataNotify})? get thHistoryMsgIds {
    switch (this) {
      case BeaconProductType.bxpC:
        return (
          enableConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_C_TH_HISTORY_ENABLE,
          enableNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_C_TH_HISTORY_ENABLE,
          dataNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_C_TH_HISTORY_DATA,
        );
      case BeaconProductType.bxpS:
        return (
          enableConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_TH_HISTORY_ENABLE,
          enableNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_TH_HISTORY_ENABLE,
          dataNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_TH_HISTORY_DATA,
        );
      default:
        return null;
    }
  }

  ({int readConfig, int readNotify, int clearConfig, int clearNotify})?
      get motionEventMsgIds {
    if (this != BeaconProductType.bxpT) return null;
    return (
      readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_T_MOTION_EVENT,
      readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_T_MOTION_EVENT,
      clearConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_T_MOTION_EVENT_CLEAR,
      clearNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_T_MOTION_EVENT_CLEAR,
    );
  }

  ({int readConfig, int readNotify, int clearConfig, int clearNotify})?
      get hallEventMsgIds {
    if (this != BeaconProductType.bxpS) return null;
    return (
      readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_HALL_EVENT,
      readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_EVENT_HALL,
      clearConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_HALL_EVENT_CLEAR,
      clearNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_HALL_EVENT_CLEAR,
    );
  }

  ({int enableConfig, int enableNotify, int dataNotify})? get pirDataMsgIds {
    if (this != BeaconProductType.pir) return null;
    return (
      enableConfig: MqttMsgId.CONFIG_MSG_ID_BLE_MK_PIR_ENABLE,
      enableNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_MK_PIR_ENABLE,
      dataNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_MK_PIR_DATA,
    );
  }

  ({int readConfig, int readNotify, int writeConfig, int writeNotify})?
      get pirParamsMsgIds {
    if (this != BeaconProductType.pir) return null;
    return (
      readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_MK_PIR_SENSITIVITY_READ,
      readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_MK_PIR_SENSITIVITY_READ,
      writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_MK_PIR_SENSITIVITY_WRITE,
      writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_MK_PIR_SENSITIVITY_WRITE,
    );
  }

  int? get pirDelayReadConfig =>
      this == BeaconProductType.pir
          ? MqttMsgId.CONFIG_MSG_ID_BLE_MK_PIR_DELAY_READ
          : null;
  int? get pirDelayReadNotify =>
      this == BeaconProductType.pir
          ? MqttMsgId.NOTIFY_MSG_ID_BLE_MK_PIR_DELAY_READ
          : null;
  int? get pirDelayWriteConfig =>
      this == BeaconProductType.pir
          ? MqttMsgId.CONFIG_MSG_ID_BLE_MK_PIR_DELAY_WRITE
          : null;
  int? get pirDelayWriteNotify =>
      this == BeaconProductType.pir
          ? MqttMsgId.NOTIFY_MSG_ID_BLE_MK_PIR_DELAY_WRITE
          : null;

  ({int enableConfig, int enableNotify, int dataNotify})? get tofDataMsgIds {
    if (this != BeaconProductType.tof) return null;
    return (
      enableConfig: MqttMsgId.CONFIG_MSG_ID_BLE_MK_TOF_ENABLE,
      enableNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_MK_TOF_ENABLE,
      dataNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_MK_TOF_DATA,
    );
  }

  ({int readConfig, int readNotify, int writeConfig, int writeNotify})?
      get tofParamsMsgIds {
    if (this != BeaconProductType.tof) return null;
    return (
      readConfig: MqttMsgId.CONFIG_MSG_ID_BLE_MK_TOF_SENSOR_PARAMS_READ,
      readNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_MK_TOF_SENSOR_PARAMS_READ,
      writeConfig: MqttMsgId.CONFIG_MSG_ID_BLE_MK_TOF_SENSOR_PARAMS_WRITE,
      writeNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_MK_TOF_SENSOR_PARAMS_WRITE,
    );
  }

  int? get tofRangeReadConfig =>
      this == BeaconProductType.tof
          ? MqttMsgId.CONFIG_MSG_ID_BLE_MK_TOF_RANGE_MODE_READ
          : null;
  int? get tofRangeReadNotify =>
      this == BeaconProductType.tof
          ? MqttMsgId.NOTIFY_MSG_ID_BLE_MK_TOF_RANGE_MODE_READ
          : null;
  int? get tofRangeWriteConfig =>
      this == BeaconProductType.tof
          ? MqttMsgId.CONFIG_MSG_ID_BLE_MK_TOF_RANGE_MODE_WRITE
          : null;
  int? get tofRangeWriteNotify =>
      this == BeaconProductType.tof
          ? MqttMsgId.NOTIFY_MSG_ID_BLE_MK_TOF_RANGE_MODE_WRITE
          : null;

  ({int enableConfig, int enableNotify, int dataNotify})? get alarmEventMsgIds {
    if (this != BeaconProductType.bxpBCR) return null;
    return (
      enableConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_CR_ALARM_EVENT_ENABLE,
      enableNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_ALARM_EVENT_ENABLE,
      dataNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_ALARM_EVENT_DATA,
    );
  }

  RemoteReminderConfig? get remoteReminderConfig {
    switch (this) {
      case BeaconProductType.bxpBD:
        return const RemoteReminderConfig(
          ledConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_BUTTON_LED,
          ledNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_BUTTON_LED,
          buzzerConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_BUTTON_BUZZER,
          buzzerNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_BUTTON_BUZZER,
        );
      case BeaconProductType.bxpBCR:
        return const RemoteReminderConfig(
          ledConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_CR_LED,
          ledNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_LED,
          buzzerConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_CR_BUZZER,
          buzzerNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_BUZZER,
          vibrationConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_B_CR_VIBRATION,
          vibrationNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_B_CR_VIBRATION,
        );
      case BeaconProductType.bxpT:
        return const RemoteReminderConfig(
          ledConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_T_LED,
          ledNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_T_LED,
        );
      case BeaconProductType.bxpS:
        return const RemoteReminderConfig(
          ledConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_LED,
          ledNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_LED,
          buzzerConfig: MqttMsgId.CONFIG_MSG_ID_BLE_BXP_S_BUZZER,
          buzzerNotify: MqttMsgId.NOTIFY_MSG_ID_BLE_BXP_S_BUZZER,
        );
      default:
        return null;
    }
  }
}

class RemoteReminderConfig {
  const RemoteReminderConfig({
    required this.ledConfig,
    required this.ledNotify,
    this.buzzerConfig,
    this.buzzerNotify,
    this.vibrationConfig,
    this.vibrationNotify,
  });

  final int ledConfig;
  final int ledNotify;
  final int? buzzerConfig;
  final int? buzzerNotify;
  final int? vibrationConfig;
  final int? vibrationNotify;
}

const accSampleRateLabels = ['1HZ', '10HZ', '25HZ', '50HZ', '100HZ'];
const accFullScaleLabels = ['±2g', '±4g', '±8g', '±16g'];
const txPowerOptions = [-40, -20, -16, -12, -8, -4, 0, 3, 4];
const batteryAdvModeLabels = ['Battery percentage', 'Battery voltage'];
const pirSensitivityLabels = ['low', 'medium', 'high'];
const pirDelayLabels = ['low delay', 'medium delay', 'high delay'];
const tofRangeModeLabels = ['Short distance', 'Long distance'];

String channelTypeLabel(int type) {
  switch (type) {
    case 0x00:
      return 'UID';
    case 0x10:
      return 'URL';
    case 0x20:
      return 'TLM';
    case 0x30:
      return 'EID';
    case 0x40:
      return 'Device info';
    case 0x50:
      return 'iBeacon';
    case 0x60:
      return 'ACC';
    case 0x70:
      return 'TH';
    case 0x80:
      return 'Tag';
    case 0xFF:
      return 'No data';
    default:
      return 'Unknown';
  }
}

String triggerTypeLabel(int type) {
  switch (type) {
    case 0:
      return 'OFF';
    case 1:
      return 'Temperature';
    case 2:
      return 'Humidity';
    case 3:
      return 'Double press button';
    case 4:
      return 'Triple press button';
    case 5:
      return 'Device moves';
    case 6:
      return 'Light';
    default:
      return 'Unknown';
  }
}
