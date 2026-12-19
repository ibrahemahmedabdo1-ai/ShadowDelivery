// Deterministic generator for assets/levels/levels_99.json.
// Usage: dart run tool/generate_levels.dart
// Every level is verified with the bot (lib/logic/bot.dart) before it is written;
// a candidate that is not beatable (with timing tolerance) is re-rolled with a new sub-seed.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../lib/logic/bot.dart';
import '../lib/logic/level_model.dart';
import '../lib/logic/level_validator.dart';
import '../lib/logic/tuning.dart';

int tierOf(int n) => n <= 15 ? 1 : (n <= 40 ? 2 : (n <= 70 ? 3 : 4));
bool isBoss(int n) => n % 10 == 0 || n == 99;
double r1(double v) => (v * 10).roundToDouble() / 10;

LevelConfig build(int n, int attempt) {
  final seed = 1000 + n * 7919 + attempt * 104729;
  final rng = Random(seed);
  final tier = tierOf(n);
  final boss = isBoss(n);
  final speed = min(380.0, 220 + 1.6 * (n - 1));
  final air = Tuning.airDistance(speed);
  final minPlat = max(190.0, speed * 0.6);
  final margin = max(160.0, speed * 0.55);
  final dur = (26 + 0.5 * n) * (boss ? 1.2 : 1.0);
  final target = speed * dur;
  final bossZoneStart = target * 0.75;

  final plats = <PlatformSpec>[];
  final drones = <DroneSpec>[];
  var lastDashX = -1e9;
  double lerp(double a, double b) => a + (b - a) * rng.nextDouble();

  double gapFrac() {
    switch (tier) {
      case 1:
        return lerp(0.30, 0.45);
      case 2:
        return lerp(0.30, 0.52);
      case 3:
        return lerp(0.35, 0.57);
      default:
        return lerp(0.35, 0.60);
    }
  }

  void add(double w, double h, double gap) {
    final x = plats.isEmpty ? 0.0 : plats.last.right + gap;
    plats.add(PlatformSpec(r1(x), r1(w), r1(h)));
  }

  add(max(560.0, minPlat + 340), 0, 0);

  final pg = [0, 0.55, 0.6, 0.65, 0.7][tier];
  final pd = tier == 1 ? 0.0 : [0, 0, 0.25, 0.4, 0.5][tier];
  while (plats.last.right < target) {
    final prev = plats.last;
    final inBoss = boss && prev.right > bossZoneStart;
    final doGap = rng.nextDouble() < (inBoss ? 0.8 : pg);
    final doDrone = rng.nextDouble() < (inBoss ? 0.8 : pd) && prev.right > 600;
    final dashGap = tier >= 3 && doGap && !doDrone &&
        prev.right - lastDashX > speed * 4.0 && rng.nextDouble() < (tier == 3 ? 0.14 : 0.2);

    double gap = 0;
    if (doGap) {
      gap = dashGap ? air * lerp(0.8, 1.1) : max(48.0, air * gapFrac());
    }
    double h = prev.h;
    if (doGap || rng.nextDouble() < 0.7) {
      final up = doGap ? 30.0 : 52.0;
      h = (prev.h + lerp(-45, up)).clamp(0.0, Tuning.maxPlatformH);
      if (!doGap && (h - prev.h).abs() < 12) h = (prev.h + 24).clamp(0.0, 40.0) == prev.h ? 0 : (prev.h + 24).clamp(0.0, 40.0);
    }
    if (dashGap) {
      lastDashX = prev.right;
      h = min(h, prev.h + 10);
    }
    if (doDrone) {
      final two = tier >= 3 && rng.nextDouble() < (inBoss ? 0.6 : 0.4);
      final w = (two ? 3 * margin + 2 * Tuning.droneW : 2 * margin + Tuning.droneW) + lerp(0, 90);
      add(w, h, gap);
      final p = plats.last;
      if (two) {
        drones.add(DroneSpec(r1(p.x + margin), p.h));
        drones.add(DroneSpec(r1(p.right - margin - Tuning.droneW), p.h));
      } else {
        final span = p.w - 2 * margin - Tuning.droneW;
        drones.add(DroneSpec(r1(p.x + margin + rng.nextDouble() * span), p.h));
      }
    } else {
      final w = dashGap ? air * 1.6 + 120 : minPlat + lerp(0, 260);
      add(w, h, gap);
    }
  }
  // finish platform
  final lastP = plats.last;
  add(520, min(lastP.h, 20), max(48.0, air * 0.35));
  final finishX = r1(plats.last.x + 380);

  // coins: lines on platforms, arcs over gaps
  final coins = <PickupSpec>[];
  for (var i = 0; i < plats.length; i++) {
    final p = plats[i];
    if (i > 0) {
      final q = plats[i - 1];
      final g = p.x - q.right;
      if (g > 1) {
        final top = min(p.surfaceY, q.surfaceY);
        for (var k = 0; k < 5; k++) {
          final t = k / 4.0;
          coins.add(PickupSpec(r1(q.right - 20 + t * (g + 40)), r1(top - 22 - 62 * sin(pi * t))));
        }
      }
    }
    final chain = tier >= 3 ? 0.8 : 0.5;
    if (i > 0 && rng.nextDouble() < chain) {
      final count = tier >= 3 ? 6 + rng.nextInt(7) : 3 + rng.nextInt(5);
      final avail = ((p.w - 160) / 34).floor();
      final c = min(count, avail);
      for (var k = 0; k < c; k++) {
        coins.add(PickupSpec(r1(p.x + 80 + k * 34), r1(p.surfaceY - 30)));
      }
    }
  }

  // packages: spread across drone-free platforms (every other one elevated)
  final total = min(6, 3 + n ~/ 25) + (boss ? 1 : 0);
  final candidates = <int>[
    for (var i = 2; i < plats.length - 1; i++)
      if (!drones.any((d) => d.x >= plats[i].x && d.x <= plats[i].right)) i
  ];
  final packages = <PickupSpec>[];
  for (var k = 0; k < total; k++) {
    final idx = candidates[((k + 0.5) / total * candidates.length).floor().clamp(0, candidates.length - 1)];
    final p = plats[idx];
    final elevated = k.isOdd;
    packages.add(PickupSpec(r1(p.x + p.w / 2), r1(p.surfaceY - (elevated ? 95 : 28))));
  }
  packages.sort((a, b) => a.x.compareTo(b.x));

  // checkpoints at ~25/50/75% on drone-free, roomy platforms
  final cps = <double>[];
  for (final f in [0.25, 0.5, 0.75]) {
    final t = target * f;
    for (final p in plats) {
      if (p.x < t || p.w < 300) continue;
      final c = r1(p.x + 120);
      if (drones.any((d) => (d.x - c).abs() < 220)) continue;
      if (cps.isEmpty || c > cps.last + 300) cps.add(c);
      break;
    }
  }

  final limit = ((finishX - Tuning.startX) / speed * (2.0 - 0.78 * (n - 1) / 98)).ceilToDouble();
  return LevelConfig(
    id: n, tier: tier, seed: seed, boss: boss, speed: r1(speed), timeLimit: limit, finishX: finishX,
    platforms: plats, coins: coins, packages: packages, drones: drones, checkpoints: cps,
  );
}

void main() {
  final levels = <LevelConfig>[];
  var rerolls = 0;
  for (var n = 1; n <= 99; n++) {
    LevelConfig? ok;
    for (var a = 0; a < 80 && ok == null; a++) {
      final c = build(n, a);
      final probs = [...validateLevel(c), ...botTimingProblems(c)];
      if (probs.isEmpty) {
        ok = c;
      } else {
        rerolls++;
      }
    }
    if (ok == null) {
      stderr.writeln('FAILED to generate a beatable level $n');
      exit(1);
    }
    levels.add(ok);
  }
  final errs = validateCollection(levels);
  if (errs.isNotEmpty) {
    stderr.writeln(errs.join('\n'));
    exit(1);
  }
  final out = {'version': 1, 'count': levels.length, 'levels': levels.map((l) => l.toJson()).toList()};
  File('assets/levels/levels_99.json').writeAsStringSync(const JsonEncoder().convert(out));
  stdout.writeln('wrote ${levels.length} levels (rerolls: $rerolls)');
}
