/// Parameter keys mirrored from Android ParamsKeyEnum and ParamsLongKeyEnum.
enum Mkgw3ParamsKey {
  // DEVICE
  reboot(0x01),
  exitConfigMode(0x02),
  password(0x03),
  ethernetMac(0x04),
  deviceName(0x05),
  productModel(0x06),
  hardwareVersion(0x07),
  manufacturer(0x08),
  bleMac(0x09),
  wifiMac(0x0A),
  productTestMode(0x0B),
  productTestButtonState(0x0C),
  productTestDeviceState(0x0D),
  resetParams(0x0E),
  indicatorSwitch(0x0F),
  ntpEnable(0x10),
  ntpUrl(0x11),
  ntpTimeZone(0x12),
  bleFirmwareVersion(0x13),

  // MQTT
  mqttHost(0x20),
  mqttPort(0x21),
  mqttClientId(0x22),
  mqttUsername(0x23, isLong: true),
  mqttPassword(0x24, isLong: true),
  mqttCleanSession(0x25),
  mqttKeepAlive(0x26),
  mqttQos(0x27),
  mqttSubscribeTopic(0x28),
  mqttPublishTopic(0x29),
  mqttLwtEnable(0x2A),
  mqttLwtQos(0x2B),
  mqttLwtRetain(0x2C),
  mqttLwtTopic(0x2D),
  mqttLwtPayload(0x2E),
  mqttConnectMode(0x2F),
  mqttCa(0x30, isLong: true),
  mqttClientCert(0x31, isLong: true),
  mqttClientKey(0x32, isLong: true),

  // WIFI / NET
  wifiSecurityType(0x40),
  wifiSsid(0x41),
  wifiPassword(0x42),
  wifiEapType(0x43),
  wifiEapUsername(0x44),
  wifiEapPassword(0x45),
  wifiEapDomainId(0x46),
  wifiEapVerifyService(0x47),
  wifiCa(0x48, isLong: true),
  wifiClientCert(0x49, isLong: true),
  wifiClientKey(0x4A, isLong: true),
  wifiDhcp(0x4B),
  wifiIpInfo(0x4C),
  networkType(0x4D),
  ethernetDhcp(0x4E),
  ethernetIpInfo(0x4F),
  wifiSearch(0x50),
  wifiSearchResult(0x51, isLong: true),

  // FILTER
  filterRssi(0x60),
  filterRelationship(0x61),
  filterMacPrecise(0x62),
  filterMacReverse(0x63),
  filterMacRules(0x64),
  filterNamePrecise(0x65),
  filterNameReverse(0x66),
  filterNameRules(0x67, isLong: true),
  reportInterval(0x68),

  // IBEACON
  iBeaconSwitch(0x70),
  iBeaconMajor(0x71),
  iBeaconMinor(0x72),
  iBeaconUuid(0x73),
  iBeaconAdInterval(0x74),
  iBeaconTxPower(0x75),
  iBeaconRssi1M(0x76),
  iBeaconConnectable(0x77),

  deviceMode(0xC0);

  const Mkgw3ParamsKey(this.code, {this.isLong = false});

  final int code;
  final bool isLong;

  static Mkgw3ParamsKey? fromCode(int code) {
    for (final key in Mkgw3ParamsKey.values) {
      if (key.code == code) {
        return key;
      }
    }
    return null;
  }

  static bool isLongKey(int code) => fromCode(code)?.isLong ?? false;
}

/// Password verification uses cmd 0x01 on the AA00 characteristic (not [Mkgw3ParamsKey.password]).
const int mkgw3PasswordVerifyCmd = 0x01;
