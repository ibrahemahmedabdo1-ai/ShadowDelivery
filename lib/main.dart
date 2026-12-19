import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ads/ad_config.dart';
import 'ads/ad_service.dart';
import 'app.dart';
import 'core/app_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  try {
    final settings = await AppSettings.load();
    final progress = await ProgressStore.load();
    final levels = await LevelRepository.load();
    final ads = AdService.create(const AdConfig(), enabled: settings.adsEnabled);
    unawaited(ads.initialize());
    runApp(ShadowDeliveryApp(
        app: AppServices(settings: settings, progress: progress, levels: levels, ads: ads)));
  } catch (e) {
    runApp(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: Text('Startup error: $e'))));
  }
}
