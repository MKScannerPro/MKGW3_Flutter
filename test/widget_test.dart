import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mkgw3_flutter/main.dart';
import 'package:mkgw3_flutter/services/app_controller.dart';
import 'package:mkgw3_flutter/ui/pages/splash_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppController.init();
  });

  testWidgets('App launches splash page', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.byType(SplashPage), findsOneWidget);
  });
}
