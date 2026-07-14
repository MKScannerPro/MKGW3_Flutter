import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class BleScanFilter {
  const BleScanFilter({
    required this.keyword,
    required this.rssiDbm,
  });

  final String keyword;
  final int rssiDbm;
}

Future<BleScanFilter?> showBleFilterDialog({
  required BuildContext context,
  required String initialKeyword,
  required int initialRssiDbm,
}) {
  return showDialog<BleScanFilter>(
    context: context,
    barrierDismissible: true,
    builder: (context) {
      final controller = TextEditingController(text: initialKeyword);
      var sliderValue = (initialRssiDbm + 127).clamp(0, 127);

      return StatefulBuilder(
        builder: (context, setState) {
          final rssiDbm = sliderValue - 127;

          return AlertDialog(
            title: const Text('Filter'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    labelText: 'Keyword',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('RSSI'),
                    Expanded(
                      child: Slider(
                        value: sliderValue.toDouble(),
                        min: 0,
                        max: 127,
                        activeColor: AppTheme.titleBarColor,
                        onChanged: (v) => setState(() => sliderValue = v.round()),
                      ),
                    ),
                    Text('$rssiDbm dBm'),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(
                  BleScanFilter(
                    keyword: controller.text.trim(),
                    rssiDbm: rssiDbm,
                  ),
                ),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
    },
  );
}
