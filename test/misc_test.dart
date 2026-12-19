import 'package:flutter_test/flutter_test.dart';
import 'package:shadow_delivery/ads/ad_config.dart';
import 'package:shadow_delivery/logic/ad_policy.dart';
import 'package:shadow_delivery/logic/level_model.dart';
import 'package:shadow_delivery/logic/progress_data.dart';
import 'package:shadow_delivery/logic/scoring.dart';

import 'helpers.dart';

void main() {
  test('combo multiplier steps every 5 chained pickups, capped at x8', () {
    expect(comboMultiplier(0), equals(1));
    expect(comboMultiplier(4), equals(1));
    expect(comboMultiplier(5), equals(2));
    expect(comboMultiplier(1000), equals(8));
    expect(coinPoints(10), equals(30));
    expect(packagePoints(0), equals(100));
  });

  test('star rules', () {
    final l = tiny(packages: const [PickupSpec(400, 232)]); // timeLimit 60
    expect(starsFor(level: l, packages: 0, falls: 0, timeLeft: 50), equals(1));
    expect(starsFor(level: l, packages: 1, falls: 1, timeLeft: 50), equals(2));
    expect(starsFor(level: l, packages: 1, falls: 0, timeLeft: 5), equals(2));
    expect(starsFor(level: l, packages: 1, falls: 0, timeLeft: 20), equals(3));
  });

  test('interstitial: every 3rd completion and respecting the cooldown', () {
    var now = DateTime(2026, 1, 1);
    final p = InterstitialPolicy(clock: () => now);
    expect(p.onLevelCompleted(), isFalse);
    expect(p.onLevelCompleted(), isFalse);
    expect(p.onLevelCompleted(), isTrue);
    p.markShown();
    expect(p.onLevelCompleted(), isFalse);
    expect(p.onLevelCompleted(), isFalse);
    expect(p.onLevelCompleted(), isFalse); // 3 levels but cooldown not elapsed
    now = now.add(const Duration(seconds: 91));
    expect(p.onLevelCompleted(), isTrue);
  });

  test('ads default to Google TEST ids unless production defines are supplied', () {
    const c = AdConfig();
    expect(c.usingTestIds, isTrue);
    expect(c.bannerId, equals(AdConfig.testBanner));
    expect(c.rewardedId, equals(AdConfig.testRewarded));
  });

  test('progress: keeps best stars/score, unlocks next, survives corrupt data', () {
    final d = ProgressData();
    expect(d.isUnlocked(1), isTrue);
    expect(d.isUnlocked(2), isFalse);
    d.record(1, 2, 500);
    d.record(1, 1, 900);
    expect(d.starsFor(1), equals(2));
    expect(d.bestFor(1), equals(900));
    expect(d.isUnlocked(2), isTrue);
    d.record(99, 3, 1);
    expect(d.highestUnlocked, equals(2));
    final back = ProgressData.decode(d.encode());
    expect(back.starsFor(1), equals(2));
    expect(ProgressData.decode('{not json').highestUnlocked, equals(1));
    expect(ProgressData.decode(null).totalStars, equals(0));
  });
}
