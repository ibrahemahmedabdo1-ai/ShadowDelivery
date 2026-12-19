import 'level_model.dart';
import 'tuning.dart';

/// Structural validation (fast; safe to run at app start-up).
List<String> validateLevel(LevelConfig l) {
  final e = <String>[];
  String p(String m) => 'level ${l.id}: $m';
  if (l.platforms.length < 2) e.add(p('needs >= 2 platforms'));
  if (l.platforms.isEmpty) return e;
  final air = Tuning.airDistance(l.speed);
  final first = l.platforms.first;
  if (first.x > Tuning.startX - 20 || first.right < Tuning.startX + 300) e.add(p('spawn platform too small'));
  for (var i = 0; i < l.platforms.length; i++) {
    final pl = l.platforms[i];
    if (pl.w < 120) e.add(p('platform $i too narrow'));
    if (pl.h < 0 || pl.h > Tuning.maxPlatformH) e.add(p('platform $i height out of range'));
    if (i > 0) {
      final prev = l.platforms[i - 1];
      final gap = pl.x - prev.right;
      if (gap < -0.01) e.add(p('platform $i overlaps previous'));
      if (gap > 1.6 * air) e.add(p('gap before platform $i too large ($gap > ${1.6 * air})'));
      final rise = pl.h - prev.h;
      if (rise > 56) e.add(p('rise before platform $i too high ($rise)'));
    }
  }
  final last = l.platforms.last;
  if (l.finishX < last.x || l.finishX > last.right) e.add(p('finishX not on last platform'));
  for (final d in l.drones) {
    final host = l.platforms.where((q) => d.x >= q.x && d.right <= q.right).toList();
    if (host.isEmpty) {
      e.add(p('drone at ${d.x} not on a platform'));
      continue;
    }
    final margin = 140.0;
    if (d.x - host.first.x < margin || host.first.right - d.right < margin) {
      e.add(p('drone at ${d.x} too close to platform edge'));
    }
    if ((host.first.h - d.platformH).abs() > 0.01) e.add(p('drone platformH mismatch'));
  }
  for (final c in l.checkpoints) {
    if (!l.platforms.any((q) => c >= q.x + 60 && c <= q.right - 60)) e.add(p('checkpoint $c not safely on a platform'));
    if (l.drones.any((d) => (d.x - c).abs() < 200)) e.add(p('checkpoint $c too close to a drone'));
  }
  if (l.packages.isEmpty) e.add(p('no packages'));
  if (l.timeLimit < (l.finishX - Tuning.startX) / l.speed * 1.15) e.add(p('time limit too tight'));
  if (l.speed < 150 || l.speed > 420) e.add(p('speed out of range'));
  return e;
}

List<String> validateCollection(List<LevelConfig> levels, {int expected = 99}) {
  final e = <String>[];
  if (levels.length != expected) e.add('expected $expected levels, got ${levels.length}');
  final seen = <String>{};
  var prevSpeed = 0.0;
  for (var i = 0; i < levels.length; i++) {
    final l = levels[i];
    if (l.id != i + 1) e.add('level index $i has id ${l.id}');
    if (l.speed < prevSpeed - 0.01) e.add('level ${l.id}: speed decreases');
    prevSpeed = l.speed;
    e.addAll(validateLevel(l));
    final fp = '${l.platforms.map((p) => '${p.w.round()}:${p.h.round()}').join(',')}|${l.drones.length}';
    if (!seen.add(fp)) e.add('level ${l.id}: layout duplicates an earlier level');
    final boss = l.id % 10 == 0 || l.id == 99;
    if (l.boss != boss) e.add('level ${l.id}: boss flag wrong');
  }
  return e;
}
