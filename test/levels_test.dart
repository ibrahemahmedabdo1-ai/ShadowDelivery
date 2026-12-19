import 'package:flutter_test/flutter_test.dart';
import 'package:shadow_delivery/logic/bot.dart';
import 'package:shadow_delivery/logic/level_validator.dart';

import 'helpers.dart';

void main() {
  final levels = loadLevels();

  test('exactly 99 levels with a valid structure', () {
    expect(levels.length, equals(99));
    final errors = validateCollection(levels);
    expect(errors.isEmpty, isTrue);
  });

  test('difficulty ramps up across tiers', () {
    expect(levels[0].speed < levels[40].speed, isTrue);
    expect(levels[40].speed < levels[98].speed, isTrue);
    expect(levels.take(15).every((l) => l.drones.length <= 4 && l.tier == 1), isTrue);
    expect(levels[15].tier, equals(2));
    expect(levels[40].tier, equals(3));
    expect(levels[70].tier, equals(4));
    final drones = (int a, int b) => levels.sublist(a, b).fold<int>(0, (s, l) => s + l.drones.length);
    expect(drones(0, 15) < drones(15, 40), isTrue);
    expect(drones(15, 40) < drones(70, 99), isTrue);
  });

  test('boss levels every 10 levels + the finale', () {
    for (final l in levels) {
      expect(l.boss, equals(l.id % 10 == 0 || l.id == 99));
    }
  });

  test('sample levels 1, 10, 50, 99 are beatable with zero falls across timing offsets', () {
    for (final id in [1, 10, 50, 99]) {
      expect(botTimingProblems(levels[id - 1]).isEmpty, isTrue);
    }
  });

  test('every one of the 99 levels is beatable', () {
    for (final l in levels) {
      final r = runBot(l);
      expect(r.completed && r.falls == 0, isTrue);
    }
  });

  test('3 stars stay reachable on time: constant-speed run leaves >= 15% time', () {
    for (final l in levels) {
      expect(runBot(l).timeLeft >= 0.15 * l.timeLimit, isTrue);
    }
  });
}
