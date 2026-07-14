import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app_version.dart';
import '../theme/app_theme.dart';
import '../theme/device_detail_theme.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const _companyName = 'MOKO TECHNOLOGY LTD.';
  static const _companyWebsite = 'www.mokosmart.com';
  static const _backgroundColor = Color(0xFFF2F2F2);
  static const _rowTextColor = Color(0xFF808080);

  Future<void> _openCompanyWebsite(BuildContext context) async {
    final uri = Uri.parse('https://$_companyWebsite');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open website')),
      );
    }
  }

  Future<File?> _findFeedbackLogFile() async {
    final candidates = <File>[];
    try {
      final docs = await getApplicationDocumentsDirectory();
      candidates.add(File('${docs.path}/MKGW3/MKGW3.txt'));
      candidates.add(File('${docs.path}/MKGW3.txt'));
    } catch (_) {}

    try {
      final external = await getExternalStorageDirectory();
      if (external != null) {
        candidates.add(File('${external.path}/MKGW3/MKGW3.txt'));
      }
    } catch (_) {}

    for (final file in candidates) {
      if (await file.exists()) {
        return file;
      }
    }
    return null;
  }

  Future<void> _onFeedbackLog(BuildContext context) async {
    final logFile = await _findFeedbackLogFile();
    if (logFile == null) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File is not exists!')),
      );
      return;
    }

    final subject = 'MKGW3_${_formatDate(DateTime.now())}';
    final uri = Uri(
      scheme: 'mailto',
      path: 'feedback@mokotechnology.com',
      query: _encodeQuery({
        'subject': subject,
        'body': 'Feedback log: ${logFile.path}',
      }),
    );

    if (!await launchUrl(uri)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open email client')),
      );
    }
  }

  String _encodeQuery(Map<String, String> params) {
    return params.entries
        .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}$month$day';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        toolbarHeight: 55,
        backgroundColor: AppTheme.titleBarColor,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: true,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: AppTheme.titleBarColor,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'About MOKO',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 40),
            Image.asset(
              'assets/images/ic_moko_logo.png',
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 16),
            Text(
              'Version: $appVersion',
              style: const TextStyle(fontSize: 15, color: DeviceDetailTheme.textPrimary),
            ),
            const SizedBox(height: 40),
            _ContactCard(
              onOpenWebsite: () => _openCompanyWebsite(context),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 300,
              child: Material(
                color: AppTheme.titleBarColor,
                borderRadius: BorderRadius.circular(6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => _onFeedbackLog(context),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      'Feedback log',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              _companyName,
              style: TextStyle(
                color: Color(0xFF333333),
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({required this.onOpenWebsite});

  final VoidCallback onOpenWebsite;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: Column(
        children: [
          const Divider(height: 1, color: DeviceDetailTheme.divider),
          _ContactRow(
            iconAsset: 'assets/images/ic_about_fax.png',
            label: 'Fax',
            value: '86-75523573370-808',
          ),
          const _InsetDivider(),
          _ContactRow(
            iconAsset: 'assets/images/ic_about_tel.png',
            label: 'Tel',
            value: '86-75523573370',
          ),
          const _InsetDivider(),
          _ContactRow(
            iconAsset: 'assets/images/ic_about_address.png',
            label: 'Add',
            value:
                '4F,Building2, Guanghui Technology Park, MinQing Rd, Longhua, Shenzhen, Guangdong, China',
            multiline: true,
          ),
          const _InsetDivider(),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset(
                  'assets/images/ic_about_manual.png',
                  width: 20,
                  height: 20,
                ),
                const SizedBox(width: 10),
                const Text('Website', style: TextStyle(fontSize: 15)),
                const SizedBox(width: 22),
                Expanded(
                  child: GestureDetector(
                    onTap: onOpenWebsite,
                    child: const Text(
                      AboutPage._companyWebsite,
                      style: TextStyle(
                        fontSize: 15,
                        color: AppTheme.titleBarColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: DeviceDetailTheme.divider),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.iconAsset,
    required this.label,
    required this.value,
    this.multiline = false,
  });

  final String iconAsset;
  final String label;
  final String value;
  final bool multiline;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(iconAsset, width: 20, height: 20),
              const SizedBox(width: 10),
              Text(label, style: const TextStyle(fontSize: 15)),
            ],
          ),
          const SizedBox(width: 48),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 15,
                color: AboutPage._rowTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InsetDivider extends StatelessWidget {
  const _InsetDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 12),
      child: Divider(height: 1, color: DeviceDetailTheme.divider),
    );
  }
}
