import 'package:flutter/material.dart';

import '../../widgets/device_detail/settings_widgets.dart';

Future<bool> confirmDeleteLastFilter(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Warning'),
      content: const Text(
        'Please confirm whether to delete it, if yes, the last option will be deleted!',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('OK'),
        ),
      ],
    ),
  );
  return result ?? false;
}

class FilterAddDeleteBar extends StatelessWidget {
  const FilterAddDeleteBar({
    super.key,
    required this.onAdd,
    required this.onDelete,
  });

  final VoidCallback onAdd;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      child: Row(
        children: [
          Expanded(
            child: BlueValueButton(text: 'Add', onTap: onAdd),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: BlueValueButton(text: 'Delete', onTap: onDelete),
          ),
        ],
      ),
    );
  }
}

void disposeControllers(List<TextEditingController> controllers) {
  for (final ctrl in controllers) {
    ctrl.dispose();
  }
}

List<TextEditingController> buildControllersFromValues(
  List<String> values, {
  bool keepOneEmpty = false,
}) {
  if (values.isEmpty && keepOneEmpty) {
    return [TextEditingController()];
  }
  return values.map((value) => TextEditingController(text: value)).toList();
}
