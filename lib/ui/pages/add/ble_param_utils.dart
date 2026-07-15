import 'dart:convert';

import 'package:mkgw3_flutter/ble/mkgw3.dart';
import 'package:mkgw3_flutter/ble/mkgw3_params_key.dart';

const defaultBlePassword = 'Moko4321';

const kMkgw3TxPowerLabels = [
  '-24dBm',
  '-21dBm',
  '-18dBm',
  '-15dBm',
  '-12dBm',
  '-9dBm',
  '-6dBm',
  '-3dBm',
  '0dBm',
  '3dBm',
  '6dBm',
  '9dBm',
  '12dBm',
  '15dBm',
  '18dBm',
  '21dBm',
];

class IpInfo {
  const IpInfo({
    this.ip = '0.0.0.0',
    this.mask = '0.0.0.0',
    this.gateway = '0.0.0.0',
    this.dns = '0.0.0.0',
  });

  final String ip;
  final String mask;
  final String gateway;
  final String dns;
}

class NearbyWifiInfo {
  const NearbyWifiInfo({
    required this.ssid,
    required this.bssid,
    required this.rssi,
  });

  final String ssid;
  final String bssid;
  final int rssi;
}

int readU8(Mkgw3ParamResult result, {int index = 0}) {
  if (result.data.isEmpty || index >= result.data.length) {
    return 0;
  }
  return result.data[index] & 0xFF;
}

/// Signed 8-bit (Java `byte`), used for BLE RSSI filter (e.g. 0xD5 → -43).
int readS8(Mkgw3ParamResult result, {int index = 0}) {
  if (result.data.isEmpty || index >= result.data.length) {
    return 0;
  }
  return (result.data[index] & 0xFF).toSigned(8);
}

int readU16(Mkgw3ParamResult result) {
  if (result.data.length < 2) {
    return 0;
  }
  return ((result.data[0] & 0xFF) << 8) | (result.data[1] & 0xFF);
}

/// Big-endian u32, matches Android [MokoUtils.toInt] for 4-byte params.
int readU32(Mkgw3ParamResult result) {
  if (result.data.length >= 4) {
    return ((result.data[0] & 0xFF) << 24) |
        ((result.data[1] & 0xFF) << 16) |
        ((result.data[2] & 0xFF) << 8) |
        (result.data[3] & 0xFF);
  }
  if (result.data.length >= 2) {
    return readU16(result);
  }
  return 0;
}

String readString(Mkgw3ParamResult result) {
  if (result.data.isEmpty) {
    return '';
  }
  return utf8.decode(result.data.where((b) => b != 0).toList()).trim();
}

String bytesToMac(List<int> bytes) {
  if (bytes.isEmpty) {
    return '';
  }
  return bytes
      .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0'))
      .join(':')
      .toUpperCase();
}

/// Compact MAC hex without separators, matching MQTT `device_info.mac`.
String bytesToMacHex(List<int> bytes) {
  if (bytes.isEmpty) {
    return '';
  }
  return bytes
      .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0'))
      .join()
      .toLowerCase();
}

String normalizeMacHex(String mac) =>
    mac.replaceAll(RegExp(r'[^0-9a-fA-F]'), '').toLowerCase();


IpInfo parseIpInfo(Mkgw3ParamResult result) {
  final data = result.data;
  if (data.length < 16) {
    return const IpInfo();
  }
  String fmt(int offset) =>
      '${data[offset] & 0xFF}.${data[offset + 1] & 0xFF}.${data[offset + 2] & 0xFF}.${data[offset + 3] & 0xFF}';
  return IpInfo(
    ip: fmt(0),
    mask: fmt(4),
    gateway: fmt(8),
    dns: fmt(12),
  );
}

List<int> encodeIpInfo(IpInfo info) {
  return [
    ..._ipToBytes(info.ip),
    ..._ipToBytes(info.mask),
    ..._ipToBytes(info.gateway),
    ..._ipToBytes(info.dns),
  ];
}

List<int> _ipToBytes(String ip) {
  final parts = ip.split('.');
  if (parts.length != 4) {
    return [0, 0, 0, 0];
  }
  return parts.map((p) => int.tryParse(p) ?? 0).toList();
}

List<String> parseLengthPrefixedStrings(List<int> data) {
  final items = <String>[];
  for (var i = 0; i < data.length;) {
    final len = data[i] & 0xFF;
    i++;
    if (i + len > data.length) {
      break;
    }
    items.add(utf8.decode(data.sublist(i, i + len)));
    i += len;
  }
  return items;
}

List<int> encodeLengthPrefixedStrings(List<String> values) {
  final bytes = <int>[];
  for (final value in values) {
    final encoded = utf8.encode(value);
    bytes.add(encoded.length & 0xFF);
    bytes.addAll(encoded);
  }
  return bytes;
}

List<String> parseMacRules(List<int> data) {
  final items = <String>[];
  for (var i = 0; i < data.length;) {
    final len = data[i] & 0xFF;
    i++;
    if (i + len > data.length) {
      break;
    }
    items.add(
      data
          .sublist(i, i + len)
          .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0'))
          .join()
          .toUpperCase(),
    );
    i += len;
  }
  return items;
}

List<int> encodeMacRules(List<String> macs) {
  final bytes = <int>[];
  for (final mac in macs) {
    final normalized = mac.replaceAll(':', '').replaceAll('-', '');
    final raw = <int>[];
    for (var i = 0; i < normalized.length; i += 2) {
      final part = normalized.substring(i, i + 2);
      raw.add(int.parse(part, radix: 16));
    }
    bytes.add(raw.length & 0xFF);
    bytes.addAll(raw);
  }
  return bytes;
}

List<NearbyWifiInfo> parseWifiSearchResult(List<int> data) {
  final results = <NearbyWifiInfo>[];
  var bssid = '';
  var ssid = '';
  for (var i = 0; i < data.length;) {
    final type = data[i] & 0xFF;
    i++;
    if (i >= data.length) break;
    final len = data[i] & 0xFF;
    i++;
    if (i + len > data.length) break;
    final chunk = data.sublist(i, i + len);
    switch (type) {
      case 0x00:
        final hex = chunk
            .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0'))
            .join();
        final builder = StringBuffer();
        for (var j = 0; j < hex.length; j += 2) {
          if (builder.isNotEmpty) builder.write(':');
          builder.write(hex.substring(j, j + 2));
        }
        bssid = builder.toString().toUpperCase();
      case 0x01:
        ssid = utf8.decode(chunk);
      case 0x02:
        final rssi = chunk.isNotEmpty ? (chunk[0] & 0xFF) : 0;
        if (ssid.isNotEmpty) {
          results.add(NearbyWifiInfo(ssid: ssid, bssid: bssid, rssi: rssi));
        }
    }
    i += len;
  }
  return results;
}

List<String> buildTimezoneLabels() {
  final labels = <String>[];
  for (var i = -24; i <= 28; i++) {
    if (i < 0) {
      if (i % 2 == 0) {
        labels.add('UTC-${(i.abs() ~/ 2).toString().padLeft(2, '0')}:00');
      } else {
        labels.add('UTC-${((i + 1).abs() ~/ 2).toString().padLeft(2, '0')}:30');
      }
    } else if (i == 0) {
      labels.add('UTC');
    } else if (i % 2 == 0) {
      labels.add('UTC+${(i ~/ 2).toString().padLeft(2, '0')}:00');
    } else {
      labels.add('UTC+${((i - 1) ~/ 2).toString().padLeft(2, '0')}:30');
    }
  }
  return labels;
}

Future<Mkgw3ParamResult> readParam(
  Mkgw3DeviceSession session,
  Mkgw3ParamsKey key,
) {
  return session.client.readParam(key.code, long: key.isLong);
}

Future<bool> writeParam(
  Mkgw3DeviceSession session,
  Mkgw3ParamsKey key,
  List<int> data,
) {
  return session.client.writeParam(key.code, data, long: key.isLong);
}

Future<bool> writeString(
  Mkgw3DeviceSession session,
  Mkgw3ParamsKey key,
  String value,
) {
  return session.client.writeStringParam(key.code, value, long: key.isLong);
}

Future<bool> writeLongString(
  Mkgw3DeviceSession session,
  Mkgw3ParamsKey key,
  String value,
) {
  return session.client.writeLongString(key.code, value);
}
