import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'services/app_controller.dart';
import 'ui/pages/splash_page.dart';
import 'ui/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppController.init();
  SystemChrome.setSystemUIOverlayStyle(AppTheme.systemOverlayStyle);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MKGW3Flutter',
      theme: AppTheme.materialTheme,
      builder: AppTheme.chromeBuilder,
      home: const SplashPage(),
    );
  }
}
