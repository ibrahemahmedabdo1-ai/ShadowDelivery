import 'dart:io' show Platform;

/// Ad configuration. DEFAULTS ARE GOOGLE TEST IDS - production IDs are only used when
/// built with:  --dart-define=ADS_USE_TEST_IDS=false --dart-define=ADMOB_BANNER_ID=... etc.
class AdConfig {
  const AdConfig();

  static const bool _enabled = bool.fromEnvironment('ADS_ENABLED', defaultValue: true);
  static const bool _useTest = bool.fromEnvironment('ADS_USE_TEST_IDS', defaultValue: true);
  static const String _banner = String.fromEnvironment('ADMOB_BANNER_ID');
  static const String _interstitial = String.fromEnvironment('ADMOB_INTERSTITIAL_ID');
  static const String _rewarded = String.fromEnvironment('ADMOB_REWARDED_ID');

  // Official Google sample unit IDs (Android).
  static const String testBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String testInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const String testRewarded = 'ca-app-pub-3940256099942544/5224354917';

  bool get globallyEnabled => _enabled;
  bool get usingTestIds => _useTest || _banner.isEmpty || _interstitial.isEmpty || _rewarded.isEmpty;

  String get bannerId => usingTestIds ? testBanner : _banner;
  String get interstitialId => usingTestIds ? testInterstitial : _interstitial;
  String get rewardedId => usingTestIds ? testRewarded : _rewarded;

  bool get platformSupported {
    try {
      return Platform.isAndroid;
    } catch (_) {
      return false;
    }
  }
}
