import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../widgets/device_detail/settings_widgets.dart';

const eapTypeOptions = [
  'PEAP-MSCHAPV2',
  'TTLS-MSCHAPV2',
  'TLS',
];

const mqttSslCertOptions = [
  'CA signed server certificate',
  'CA certificate',
  'Self signed certificates',
];

/// Connect mode for MQTT: 0=TCP, 1=CA signed, 2=CA file/URL, 3=Self signed.
List<String> mqttConnectModeOptions({bool bleProvision = true}) {
  return const [
    'TCP',
    'CA signed server certificate',
    'CA certificate',
    'Self signed certificates',
  ];
}

Future<String?> pickCertFile() async {
  final result = await FilePicker.platform.pickFiles(type: FileType.any);
  final path = result?.files.single.path;
  if (path == null || path.isEmpty) {
    return null;
  }
  return path;
}

Future<List<int>?> readCertFileBytes(String path) async {
  final file = File(path);
  if (!await file.exists()) {
    return null;
  }
  return file.readAsBytes();
}

class CertFileSelectRow extends StatelessWidget {
  const CertFileSelectRow({
    super.key,
    required this.label,
    required this.fileName,
    required this.onSelect,
  });

  final String label;
  final String fileName;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                fileName.isEmpty ? 'No file selected' : fileName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ),
            const SizedBox(width: 8),
            BlueValueButton(text: 'Select File', onTap: onSelect),
          ],
        ),
      ],
    );
  }
}

String fileNameOf(String path) {
  if (path.isEmpty) return '';
  final normalized = path.replaceAll('\\', '/');
  final index = normalized.lastIndexOf('/');
  return index >= 0 ? normalized.substring(index + 1) : path;
}
