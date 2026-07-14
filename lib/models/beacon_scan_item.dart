/// BLE beacon entry from MQTT 3070 scan reports.
class BeaconScanItem {
  BeaconScanItem({
    required this.typeCode,
    required this.mac,
    required this.rssi,
    this.advName = '',
    this.rawData = '',
    this.parsed,
  });

  final int typeCode;
  final String mac;
  final int rssi;
  final String advName;
  final String rawData;
  final Map<String, dynamic>? parsed;

  String get typeName => typeCodeName(typeCode);

  static const Map<int, String> _typeNames = {
    0: 'iBeacon',
    1: 'Eddystone-UID',
    2: 'Eddystone-URL',
    3: 'Eddystone-TLM',
    4: 'BXP-DeviceInfo',
    5: 'BXP-ACC',
    6: 'BXP-TH',
    7: 'BXP-Button',
    8: 'BXP-T/S',
    9: 'PIR',
    10: 'Other',
    11: 'TOF',
    12: 'NanoBeacon',
  };

  static String typeCodeName(int typeCode) {
    return _typeNames[typeCode] ?? 'Unknown($typeCode)';
  }

  factory BeaconScanItem.fromJson(Map<String, dynamic> json) {
    final typeCode = _readInt(json['type_code'] ?? json['typeCode']) ?? 0;
    final mac = (json['mac'] as String? ?? '').toLowerCase();
    final rssi = _readInt(json['rssi']) ?? 0;
    final advName = json['adv_name'] as String? ?? json['advName'] as String? ?? '';
    final rawData = json['raw_data'] as String? ?? json['rawData'] as String? ?? '';

    Map<String, dynamic>? parsed;
    final knownKeys = {
      'type_code',
      'typeCode',
      'mac',
      'rssi',
      'adv_name',
      'advName',
      'raw_data',
      'rawData',
      'connectable',
    };
    final extras = <String, dynamic>{};
    json.forEach((key, value) {
      if (!knownKeys.contains(key)) {
        extras[key] = value;
      }
    });
    if (extras.isNotEmpty) {
      parsed = extras;
    }

    return BeaconScanItem(
      typeCode: typeCode,
      mac: mac,
      rssi: rssi,
      advName: advName,
      rawData: rawData,
      parsed: parsed,
    );
  }

  static List<BeaconScanItem> listFrom3070Data(Object? data) {
    if (data is List) {
      return data
          .whereType<Map>()
          .map(
            (item) => BeaconScanItem.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          )
          .toList();
    }
    if (data is Map) {
      final items = data['items'];
      if (items is List) {
        return listFrom3070Data(items);
      }
      return [
        BeaconScanItem.fromJson(
          data.map((key, value) => MapEntry(key.toString(), value)),
        ),
      ];
    }
    return const [];
  }

  Map<String, dynamic> toJson() => {
        'type_code': typeCode,
        'mac': mac,
        'rssi': rssi,
        if (advName.isNotEmpty) 'adv_name': advName,
        if (rawData.isNotEmpty) 'raw_data': rawData,
        if (parsed != null) ...parsed!,
      };

  static int? _readInt(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is int) {
      return value;
    }
    return int.tryParse(value.toString());
  }
}
