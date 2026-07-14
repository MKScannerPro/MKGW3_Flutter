/// GATT UUIDs for MKGW3 BLE protocol (mirrors Android OrderServices / OrderCHAR).
class Mkgw3Uuids {
  Mkgw3Uuids._();

  static const advServiceData = '0000aa0f-0000-1000-8000-00805f9b34fb';

  static const deviceInfoService = '0000180a-0000-1000-8000-00805f9b34fb';
  static const customService = '0000aa00-0000-1000-8000-00805f9b34fb';

  static const passwordChar = '0000aa00-0000-1000-8000-00805f9b34fb';
  static const disconnectChar = '0000aa01-0000-1000-8000-00805f9b34fb';
  static const paramsChar = '0000aa03-0000-1000-8000-00805f9b34fb';

  static const modelNumberChar = '00002a24-0000-1000-8000-00805f9b34fb';
  static const firmwareRevisionChar = '00002a26-0000-1000-8000-00805f9b34fb';
  static const hardwareRevisionChar = '00002a27-0000-1000-8000-00805f9b34fb';
  static const softwareRevisionChar = '00002a28-0000-1000-8000-00805f9b34fb';
  static const manufacturerNameChar = '00002a29-0000-1000-8000-00805f9b34fb';
}
