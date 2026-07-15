import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../models/gateway_device.dart';
import '../../../services/app_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/device_detail/settings_widgets.dart';
import '../home_page.dart';

/// Matches Android [ModifyNameKgw3Activity]: set gateway nickname after first config.
class ModifyNamePage extends StatefulWidget {
  const ModifyNamePage({super.key, required this.device});

  final GatewayDevice device;

  @override
  State<ModifyNamePage> createState() => _ModifyNamePageState();
}

class _ModifyNamePageState extends State<ModifyNamePage> {
  late final TextEditingController _nameCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.device.name);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Device name cannot be empty')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final updated = widget.device.copyWith(name: name);
      await AppController.instance.updateDevice(updated);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        AppTheme.slidePageRoute(const HomePage()),
        (route) => false,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Modify Device Name',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SettingsCard(
            child: TextField(
              controller: _nameCtrl,
              autofocus: true,
              maxLength: 20,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[ -~]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Device Name',
                counterText: '',
                border: UnderlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.titleBarColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _saving ? null : _done,
              child: Text(_saving ? 'Saving...' : 'Done'),
            ),
          ),
        ],
      ),
    );
  }
}
