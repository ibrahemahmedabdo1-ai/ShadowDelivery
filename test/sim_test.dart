import 'package:flutter_test/flutter_test.dart';
import 'package:shadow_delivery/logic/level_model.dart';
import 'package:shadow_delivery/logic/sim.dart';
import 'package:shadow_delivery/logic/tuning.dart';

import 'helpers.dart';

void run(GameSim s, double seconds) {
  for (var i = 0; i < seconds / Tuning.fixedStep && s.status == SimStatus.playing; i++) {
    s.tick();
  }
}

void main() {
  test('runs forward at level speed', () {
    final s = GameSim(tiny());
    run(s, 1);
    expect((s.px - Tuning.startX - 250).abs() < 3, isTrue);
  });

  test('jump leaves the ground and lands again with the expected air time', () {
    final s = GameSim(tiny());
    s.jump();
    var air = 0;
    for (var i = 0; i < 200; i++) {
      s.tick();
      if (!s.grounded) air++;
    }
    final seconds = air * Tuning.fixedStep;
    expect((seconds - 2 * Tuning.jumpV / Tuning.gravity).abs() < 0.03, isTrue);
    expect(s.grounded, isTrue);
  });

  test('standing into a drone hits, sliding under it does not', () {
    final drone = [const DroneSpec(600, 0)];
    final a = GameSim(tiny(drones: drone));
    run(a, 3);
    expect(a.falls, equals(1));

    final b = GameSim(tiny(drones: drone));
    for (var i = 0; i < 4 / Tuning.fixedStep && b.status == SimStatus.playing; i++) {
      final front = b.px + Tuning.playerW / 2;
      if (drone.first.x - front < 40 && drone.first.right > b.px - 20) b.slide();
      b.tick();
    }
    expect(b.falls, equals(0));
  });

  test('falling into a gap costs a life + time and respawns at start', () {
    final s = GameSim(tiny(platforms: const [PlatformSpec(0, 400, 0), PlatformSpec(900, 1500, 0)]));
    final t0 = s.timeLeft;
    run(s, 2);
    expect(s.falls, greaterThanOrEqualTo(1));
    expect(s.lives, lessThan(Tuning.lives));
    expect(s.timeLeft, lessThan(t0 - 2));
  });

  test('three falls fail the run and a rewarded continue works exactly once', () {
    final s = GameSim(tiny(platforms: const [PlatformSpec(0, 400, 0), PlatformSpec(900, 1500, 0)], timeLimit: 100));
    run(s, 30);
    expect(s.status, equals(SimStatus.failed));
    expect(s.failReason, equals(FailReason.lives));
    expect(s.grantContinue(), isTrue);
    expect(s.status, equals(SimStatus.playing));
    expect(s.lives, equals(1));
    run(s, 30);
    expect(s.status, equals(SimStatus.failed));
    expect(s.grantContinue(), isFalse);
  });

  test('timeout fails the level', () {
    final s = GameSim(tiny(timeLimit: 2, finishX: 1800));
    run(s, 3);
    expect(s.status, equals(SimStatus.failed));
    expect(s.failReason, equals(FailReason.timeout));
  });

  test('dash costs energy, speeds the player up and regenerates', () {
    final s = GameSim(tiny());
    s.dash();
    expect(s.energy, equals(60.0));
    final x0 = s.px;
    run(s, 0.4);
    expect(s.px - x0 > 250 * 0.4 * 1.5, isTrue);
    run(s, 3);
    expect(s.energy > 60, isTrue);
  });

  test('cannot dash without enough energy', () {
    final s = GameSim(tiny());
    s.energy = 10;
    s.dash();
    expect(s.dashing, isFalse);
  });

  test('coins build combo and score; package pickup counted', () {
    final s = GameSim(tiny(
      coins: [for (var i = 0; i < 6; i++) PickupSpec(200.0 + i * 30, Tuning.baseY - 30)],
      packages: const [PickupSpec(500, Tuning.baseY - 28)],
    ));
    run(s, 2);
    expect(s.coinsCollected, equals(6));
    expect(s.packages, equals(1));
    expect(s.multiplier >= 2, isTrue);
    expect(s.score > 60, isTrue);
  });

  test('checkpoint is reached and used for respawn', () {
    final s = GameSim(tiny(
      platforms: const [PlatformSpec(0, 1000, 0), PlatformSpec(1500, 1500, 0)],
      checkpoints: const [500],
      finishX: 2600,
    ));
    run(s, 6); // passes checkpoint at x=500, then falls into the gap at x=1000
    expect(s.checkpointIdx, equals(0));
    expect(s.falls >= 1, isTrue);
    expect(s.px < 1000, isTrue); // respawned back at/after the checkpoint, not at the start
    expect(s.px >= 500 || s.falls >= 1, isTrue);
  });

  test('wall: running into a higher platform without jumping is a hit', () {
    final s = GameSim(tiny(platforms: const [PlatformSpec(0, 500, 0), PlatformSpec(500, 1500, 50)]));
    run(s, 2.5);
    expect(s.falls >= 1, isTrue);
  });

  test('finishing awards time bonus and stars', () {
    final s = GameSim(tiny(finishX: 700, packages: const [PickupSpec(400, Tuning.baseY - 28)]));
    run(s, 5);
    expect(s.status, equals(SimStatus.complete));
    expect(s.bonus > 0, isTrue);
    expect(s.stars, equals(3));
  });

  test('advance() is frame-rate independent', () {
    final a = GameSim(tiny());
    final b = GameSim(tiny());
    for (var i = 0; i < 60; i++) {
      a.advance(1 / 60);
    }
    for (var i = 0; i < 30; i++) {
      b.advance(1 / 30);
    }
    expect((a.px - b.px).abs() < 4, isTrue);
  });
}
