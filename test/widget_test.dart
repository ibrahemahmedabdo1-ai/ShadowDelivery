import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shadow_delivery/ads/ad_service.dart';
import 'package:shadow_delivery/app.dart';
import 'package:shadow_delivery/core/app_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Arabic home screen renders its main navigation', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final services = AppServices(
      settings: AppSettings(prefs),
      progress: ProgressStore(prefs),
      levels: LevelRepository.parse(
        File('assets/levels/levels_99.json').readAsStringSync(),
      ),
      ads: NoopAdService(),
    );

    await tester.pumpWidget(ShadowDeliveryApp(app: services));
    await tester.pumpAndSettle();

    expect(find.text('توصيل الظل'), findsOneWidget);
    expect(find.text('العب'), findsOneWidget);
    expect(find.text('المراحل'), findsOneWidget);
    expect(find.text('الإعدادات'), findsOneWidget);
  });
}
