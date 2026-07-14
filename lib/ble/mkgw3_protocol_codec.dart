import 'dart:convert';
import 'dart:typed_data';

import 'package:mkgw3_flutter/ble/mkgw3_params_key.dart';

/// MKGW3 BLE frame codec (mirrors Android ParamsTask / SetPasswordTask).
class Mkgw3ProtocolCodec {
  Mkgw3ProtocolCodec._();

  static const int headSingle = 0xED;
  static const int headPacket = 0xEE;

  static const int flagRead = 0x00;
  static const int flagWrite = 0x01;
  static const int flagNotify = 0x02;

  /// Max payload bytes per EE packet (user-specified; Android uses 238).
  static const int dataLengthMax = 160;

  static List<int> buildRead(int key, {bool long = false}) {
    if (long) {
      return [headPacket, flagRead, key, 0x00];
    }
    return [headSingle, flagRead, key, 0x00];
  }

  static List<int> buildWrite(int key, List<int> data, {bool long = false}) {
    if (long) {
      final packets = splitLongWrite(key: key, data: data);
      if (packets.length != 1) {
        throw ArgumentError('Use splitLongWrite for multi-packet EE writes');
      }
      return packets.first;
    }
    return [headSingle, flagWrite, key, data.length, ...data];
  }

  /// Password frame on AA00: `ED 01 01 LEN passwordBytes`.
  static List<int> buildPasswordWrite(String password) {
    final bytes = utf8.encode(password);
    return [
      headSingle,
      flagWrite,
      mkgw3PasswordVerifyCmd,
      bytes.length,
      ...bytes,
    ];
  }

  static List<List<int>> splitLongWrite({
    required int key,
    required List<int> data,
  }) {
    if (data.isEmpty) {
      return [
        [headPacket, flagWrite, key, 0x01, 0x00, 0x00],
      ];
    }

    final packetCount = (data.length + dataLengthMax - 1) ~/ dataLengthMax;
    final packets = <List<int>>[];
    for (var index = 0; index < packetCount; index++) {
      final start = index * dataLengthMax;
      final end = (start + dataLengthMax > data.length)
          ? data.length
          : start + dataLengthMax;
      final chunk = data.sublist(start, end);
      packets.add([
        headPacket,
        flagWrite,
        key,
        packetCount,
        index,
        chunk.length,
        ...chunk,
      ]);
    }
    return packets;
  }

  static Mkgw3ParsedResponse? parseResponse(List<int> value) {
    if (value.isEmpty) {
      return null;
    }
    final header = value[0];
    if (header == headSingle) {
      if (value.length < 4) {
        return null;
      }
      return Mkgw3ParsedResponse(
        header: header,
        flag: value[1],
        key: value[2] & 0xFF,
        payload: value.length > 4 ? value.sublist(4) : const [],
        length: value[3] & 0xFF,
        raw: value,
      );
    }
    if (header == headPacket) {
      if (value.length < 6) {
        return null;
      }
      final length = value[5] & 0xFF;
      return Mkgw3ParsedResponse(
        header: header,
        flag: value[1],
        key: value[2] & 0xFF,
        packetCount: value[3] & 0xFF,
        packetIndex: value[4] & 0xFF,
        length: length,
        payload: value.length >= 6 + length
            ? value.sublist(6, 6 + length)
            : const [],
        raw: value,
      );
    }
    return null;
  }

  static bool isPasswordSuccess(List<int> value) {
    if (value.length < 5) {
      return false;
    }
    return value[0] == headSingle &&
        value[1] == flagWrite &&
        value[2] == mkgw3PasswordVerifyCmd &&
        value[3] == 0x01 &&
        value[4] == 0x01;
  }

  static bool isWriteSuccess(List<int> value, int key) {
    if (value.isEmpty || value[0] != headSingle) {
      return false;
    }
    if (value.length < 5) {
      return false;
    }
    return value[1] == flagWrite &&
        (value[2] & 0xFF) == key &&
        value.last == 0x01;
  }

  static bool isLongWriteAck(List<int> value, int key) {
    if (value.length < 5 || value[0] != headPacket) {
      return false;
    }
    return value[1] == flagWrite &&
        (value[2] & 0xFF) == key &&
        value[4] == 0x01;
  }

  static List<int> reassembleReadPackets(List<List<int>> packets) {
    if (packets.isEmpty) {
      return const [];
    }
    final first = packets.first;
    if (first.isEmpty || first[0] != headPacket) {
      return const [];
    }
    final key = first[2] & 0xFF;
    final buffer = BytesBuilder();
    for (final packet in packets) {
      if (packet.length < 6) {
        continue;
      }
      final length = packet[5] & 0xFF;
      if (packet.length >= 6 + length) {
        buffer.add(packet.sublist(6, 6 + length));
      }
    }
    final data = buffer.toBytes();
    final lengthBytes = _u16Bytes(data.length);
    return [
      headPacket,
      flagRead,
      key,
      lengthBytes[0],
      lengthBytes[1],
      ...data,
    ];
  }

  static List<int> reassembleNotifyPackets(List<List<int>> packets) {
    if (packets.isEmpty) {
      return const [];
    }
    final first = packets.first;
    if (first.isEmpty || first[0] != headPacket) {
      return const [];
    }
    final key = first[2] & 0xFF;
    final buffer = BytesBuilder();
    for (final packet in packets) {
      if (packet.length < 6) {
        continue;
      }
      final length = packet[5] & 0xFF;
      if (packet.length >= 6 + length) {
        buffer.add(packet.sublist(6, 6 + length));
      }
    }
    final data = buffer.toBytes();
    final lengthBytes = _u16Bytes(data.length);
    return [
      headPacket,
      flagNotify,
      key,
      lengthBytes[0],
      lengthBytes[1],
      ...data,
    ];
  }

  static List<int> extractPayload(List<int> value) {
    final parsed = parseResponse(value);
    if (parsed == null) {
      return const [];
    }
    if (parsed.header == headSingle) {
      return parsed.payload;
    }
    if (parsed.header == headPacket && value.length >= 5) {
      return value.sublist(5);
    }
    return parsed.payload;
  }

  static List<int> u8(int value) => [value & 0xFF];

  static List<int> u16(int value) => _u16Bytes(value);

  static List<int> u32(int value) => _u32Bytes(value);

  static List<int> stringBytes(String value) => utf8.encode(value);

  static List<int> _u16Bytes(int value) => [
        (value >> 8) & 0xFF,
        value & 0xFF,
      ];

  static List<int> _u32Bytes(int value) => [
        (value >> 24) & 0xFF,
        (value >> 16) & 0xFF,
        (value >> 8) & 0xFF,
        value & 0xFF,
      ];
}

class Mkgw3ParsedResponse {
  const Mkgw3ParsedResponse({
    required this.header,
    required this.flag,
    required this.key,
    required this.payload,
    required this.length,
    required this.raw,
    this.packetCount,
    this.packetIndex,
  });

  final int header;
  final int flag;
  final int key;
  final List<int> payload;
  final int length;
  final List<int> raw;
  final int? packetCount;
  final int? packetIndex;
}
