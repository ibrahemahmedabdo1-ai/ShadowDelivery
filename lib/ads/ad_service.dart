import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../logic/ad_policy.dart';
import 'ad_config.dart';

/// Abstraction so the game never touches the SDK directly (and tests can fake it).
abstract class AdService {
  Future<void> initialize();
  Widget banner();
  Future<void> maybeShowInterstitialAfterLevel();
  bool get rewardedReady;

  /// Returns true only if the user actually earned the reward.
  Future<bool> showRewarded();
  Future<bool> privacyOptionsRequired();
  Future<void> showPrivacyOptions();
  void dispose();

  /// Runtime kill-switch used by Settings (and by tests).
  set enabled(bool v);

  static AdService create(AdConfig config, {required bool enabled}) {
    if (!config.globallyEnabled || !config.platformSupported) return NoopAdService();
    return GoogleAdService(config)..enabled = enabled;
  }
}

class NoopAdService implements AdService {
  @override
  Future<void> initialize() async {}
  @override
  Widget banner() => const SizedBox.shrink();
  @override
  Future<void> maybeShowInterstitialAfterLevel() async {}
  @override
  bool get rewardedReady => false;
  @override
  Future<bool> showRewarded() async => false;
  @override
  Future<bool> privacyOptionsRequired() async => false;
  @override
  Future<void> showPrivacyOptions() async {}
  @override
  void dispose() {}
  @override
  set enabled(bool v) {}
}

class GoogleAdService implements AdService {
  GoogleAdService(this.config);
  final AdConfig config;
  final InterstitialPolicy _policy = InterstitialPolicy();
  bool _enabled = true;
  bool _ready = false;
  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;

  @override
  set enabled(bool v) {
    _enabled = v;
    if (v && _ready) {
      _loadInterstitial();
      _loadRewarded();
    }
  }

  @override
  Future<void> initialize() async {
    // UMP consent first (GDPR/EEA); ads are only requested when consent allows it.
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((FormError? e) {
          if (e != null) debugPrint('UMP form error: ${e.message}');
          if (!done.isCompleted) done.complete();
        });
      },
      (FormError e) {
        debugPrint('UMP update error: ${e.message}');
        if (!done.isCompleted) done.complete();
      },
    );
    await done.future.timeout(const Duration(seconds: 20), onTimeout: () {});
    if (await ConsentInformation.instance.canRequestAds()) {
      await MobileAds.instance.initialize();
      _ready = true;
      if (_enabled) {
        _loadInterstitial();
        _loadRewarded();
      }
    }
  }

  void _loadInterstitial() {
    if (!_ready || _interstitial != null) return;
    InterstitialAd.load(
      adUnitId: config.interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (e) => debugPrint('interstitial load failed: ${e.message}'),
      ),
    );
  }

  void _loadRewarded() {
    if (!_ready || _rewarded != null) return;
    RewardedAd.load(
      adUnitId: config.rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewarded = ad,
        onAdFailedToLoad: (e) => debugPrint('rewarded load failed: ${e.message}'),
      ),
    );
  }

  @override
  Widget banner() => (_enabled && _ready) ? _BannerSlot(config.bannerId) : const SizedBox.shrink();

  @override
  Future<void> maybeShowInterstitialAfterLevel() async {
    if (!_enabled || !_ready) return;
    if (!_policy.onLevelCompleted()) return;
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    _interstitial = null;
    final closed = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadInterstitial();
        if (!closed.isCompleted) closed.complete();
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        a.dispose();
        _loadInterstitial();
        if (!closed.isCompleted) closed.complete();
      },
    );
    _policy.markShown();
    await ad.show();
    await closed.future.timeout(const Duration(minutes: 2), onTimeout: () {});
  }

  @override
  bool get rewardedReady => _enabled && _ready && _rewarded != null;

  @override
  Future<bool> showRewarded() async {
    final ad = _rewarded;
    if (!_enabled || ad == null) {
      _loadRewarded();
      return false;
    }
    _rewarded = null;
    var earned = false;
    final closed = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadRewarded();
        if (!closed.isCompleted) closed.complete();
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        a.dispose();
        _loadRewarded();
        if (!closed.isCompleted) closed.complete();
      },
    );
    await ad.show(onUserEarnedReward: (view, reward) => earned = true);
    await closed.future.timeout(const Duration(minutes: 3), onTimeout: () {});
    return earned;
  }

  @override
  Future<bool> privacyOptionsRequired() async =>
      await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
      PrivacyOptionsRequirementStatus.required;

  @override
  Future<void> showPrivacyOptions() async {
    await ConsentForm.showPrivacyOptionsForm((FormError? e) {
      if (e != null) debugPrint('privacy form error: ${e.message}');
    });
  }

  @override
  void dispose() {
    _interstitial?.dispose();
    _rewarded?.dispose();
  }
}

class _BannerSlot extends StatefulWidget {
  const _BannerSlot(this.unitId);
  final String unitId;
  @override
  State<_BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends State<_BannerSlot> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _ad = BannerAd(
      adUnitId: widget.unitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, e) {
          ad.dispose();
          _ad = null;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return SizedBox(width: ad.size.width.toDouble(), height: ad.size.height.toDouble(), child: AdWidget(ad: ad));
  }
}
