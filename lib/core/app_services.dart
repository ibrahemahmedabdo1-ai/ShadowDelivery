import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ads/ad_service.dart';
import '../logic/level_model.dart';
import '../logic/level_validator.dart';
import '../logic/progress_data.dart';

class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs)
      : lang = _prefs.getString('lang') ?? 'ar',
        adsEnabled = _prefs.getBool('adsEnabled') ?? true;

  final SharedPreferences _prefs;
  String lang;
  bool adsEnabled;

  static Future<AppSettings> load() async => AppSettings(await SharedPreferences.getInstance());

  Future<void> setLang(String v) async {
    lang = v;
    notifyListeners();
    await _prefs.setString('lang', v);
  }

  Future<void> setAdsEnabled(bool v) async {
    adsEnabled = v;
    notifyListeners();
    await _prefs.setBool('adsEnabled', v);
  }
}

class ProgressStore extends ChangeNotifier {
  ProgressStore(this._prefs) : data = ProgressData.decode(_prefs.getString('progress_v1'));
  final SharedPreferences _prefs;
  ProgressData data;

  static Future<ProgressStore> load() async => ProgressStore(await SharedPreferences.getInstance());

  Future<void> record(int id, int stars, int score) async {
    data.record(id, stars, score);
    notifyListeners();
    await _prefs.setString('progress_v1', data.encode());
  }

  Future<void> reset() async {
    data = ProgressData();
    notifyListeners();
    await _prefs.remove('progress_v1');
  }
}

class LevelRepository {
  static const assetPath = 'assets/levels/levels_99.json';

  /// Loads and structurally validates the 99 levels. Throws [StateError] if invalid.
  static Future<List<LevelConfig>> load() async {
    final raw = await rootBundle.loadString(assetPath);
    final levels = parse(raw);
    final errors = validateCollection(levels);
    if (errors.isNotEmpty) throw StateError('Invalid level data: ${errors.take(5).join('; ')}');
    return levels;
  }

  static List<LevelConfig> parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return (j['levels'] as List)
        .map((e) => LevelConfig.fromJson((e as Map).cast<String, Object?>()))
        .toList(growable: false);
  }
}

class AppServices {
  AppServices({required this.settings, required this.progress, required this.levels, required this.ads});
  final AppSettings settings;
  final ProgressStore progress;
  final List<LevelConfig> levels;
  final AdService ads;
}
