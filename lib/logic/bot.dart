import 'level_model.dart';
import 'sim.dart';
import 'tuning.dart';

/// Autopilot used to prove levels are beatable. [edgeLead]/[wallLead] shift the
/// timing (seconds early) to prove the human timing window is forgiving.
class Bot {
  Bot({this.edgeLead = 0.0, this.wallLead = 0.2});
  final double edgeLead, wallLead;

  void act(GameSim s) {
    if (!s.grounded) return;
    final p = s.platformAt(s.px);
    if (p == null) return;
    final v = s.level.speed;
    final front = s.px + Tuning.playerW / 2;
    final next = s.nextPlatform(p);
    if (next != null) {
      if (next.x > p.right + 0.01) {
        final edgeDist = p.right - s.px;
        if (edgeDist <= v * edgeLead + v * Tuning.fixedStep * 1.5) {
          s.jump();
          if (next.x - p.right > 0.62 * Tuning.airDistance(v)) s.dash();
        }
      } else if (next.h > p.h + 6 && next.x - front <= v * wallLead) {
        s.jump();
      }
    }
    for (final d in s.level.drones) {
      if (d.x - front <= v * 0.12 && d.right >= s.px - Tuning.playerW / 2 && s.slideT <= 0.05) {
        s.slide();
      }
    }
  }
}

class BotReport {
  BotReport(this.completed, this.falls, this.timeLeft, this.stars, this.reason);
  final bool completed;
  final int falls;
  final double timeLeft;
  final int stars;
  final FailReason reason;
  @override
  String toString() => 'completed=$completed falls=$falls timeLeft=${timeLeft.toStringAsFixed(1)} reason=$reason';
}

BotReport runBot(LevelConfig level, {double edgeLead = 0.0, double wallLead = 0.2}) {
  final sim = GameSim(level);
  final bot = Bot(edgeLead: edgeLead, wallLead: wallLead);
  final maxSteps = (level.timeLimit / Tuning.fixedStep).ceil() + 10;
  for (var i = 0; i < maxSteps && sim.status == SimStatus.playing; i++) {
    bot.act(sim);
    sim.tick();
  }
  return BotReport(sim.status == SimStatus.complete, sim.falls, sim.timeLeft, sim.stars, sim.failReason);
}

/// A level counts as beatable only if the bot clears it with ZERO falls across a
/// grid of timing offsets (so there is a real human-sized timing window).
List<String> botTimingProblems(LevelConfig level) {
  final problems = <String>[];
  for (final e in const [0.0, 0.03, 0.06]) {
    for (final w in const [0.16, 0.2, 0.24]) {
      final r = runBot(level, edgeLead: e, wallLead: w);
      if (!r.completed || r.falls > 0) {
        problems.add('level ${level.id}: bot failed (edgeLead=$e wallLead=$w): $r');
      }
    }
  }
  return problems;
}
