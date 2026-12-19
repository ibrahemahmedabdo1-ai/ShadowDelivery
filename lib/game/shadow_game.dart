import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../logic/level_model.dart';
import '../logic/sim.dart';
import '../logic/tuning.dart';
import 'hud_state.dart';
import 'layers.dart';

class Spark {
  Spark(this.x, this.y, this.vx, this.vy, this.color) : life = 0.5;
  double x, y, vx, vy, life;
  final Color color;
}

/// Flame game: renders [GameSim] state. All rules live in the sim (unit-tested).
class ShadowGame extends FlameGame {
  ShadowGame({required this.level, this.onStatus}) : sim = GameSim(level);

  final LevelConfig level;
  final GameSim sim;
  final ValueChanged<SimStatus>? onStatus;
  final ValueNotifier<HudState> hud = ValueNotifier(HudState.initial);
  final List<Spark> sparks = [];
  bool showHitboxes = false;
  double clock = 0;
  double hitFlash = 0;
  SimStatus _lastStatus = SimStatus.playing;
  bool _disposed = false;

  double get scale => size.y / Tuning.viewH;
  double get viewW => size.x / scale;
  double get cameraX => sim.px - Tuning.playerScreenX;

  @override
  Color backgroundColor() => const Color(0xFF070B1A);

  @override
  Future<void> onLoad() async {
    await addAll([
      SkyLayer(),
      SkylineLayer(priority: 1, factor: 0.08, baseY: 250, minH: 70, maxH: 190, minW: 22, maxW: 46,
          fill: const Color(0xFF111A38), windows: false, seed: 11),
      SkylineLayer(priority: 2, factor: 0.2, baseY: 285, minH: 60, maxH: 150, minW: 30, maxW: 64,
          fill: const Color(0xFF0D1430), windows: true, seed: 23),
      SkylineLayer(priority: 3, factor: 0.45, baseY: 330, minH: 50, maxH: 120, minW: 44, maxW: 90,
          fill: const Color(0xFF0A1024), windows: true, seed: 37),
      WorldLayer(),
      RainLayer(),
    ]);
    _pushHud();
  }

  // ---- input (called from Flutter overlay / keyboard) ---------------------
  void jump() => sim.jump();
  void slide() => sim.slide();
  void dash() => sim.dash();

  @override
  void update(double dt) {
    if (_disposed) return;
    final wasPlaying = sim.status == SimStatus.playing;
    if (wasPlaying) {
      sim.advance(dt);
      clock += dt;
    } else {
      clock += dt * 0.5;
    }
    _consumeEvents();
    if (hitFlash > 0) hitFlash = math.max(0, hitFlash - dt);
    _updateSparks(dt);
    super.update(dt);
    _pushHud();
    if (sim.status != _lastStatus) {
      _lastStatus = sim.status;
      onStatus?.call(_lastStatus);
    }
  }

  void _consumeEvents() {
    for (final e in sim.events) {
      switch (e) {
        case SimEvent.hit:
        case SimEvent.fall:
          hitFlash = 0.35;
          HapticFeedback.mediumImpact();
          break;
        case SimEvent.coin:
          _burst(sim.px + 10, sim.feetY - 30, const Color(0xFF2EF2E0));
          break;
        case SimEvent.package:
          HapticFeedback.lightImpact();
          _burst(sim.px + 10, sim.feetY - 30, const Color(0xFFFFC857));
          break;
        case SimEvent.checkpoint:
          HapticFeedback.selectionClick();
          break;
        default:
          break;
      }
    }
    sim.events.clear();
  }

  void _burst(double x, double y, Color c) {
    for (var i = 0; i < 8 && sparks.length < 80; i++) {
      final a = i / 8 * math.pi * 2;
      sparks.add(Spark(x, y, math.cos(a) * 90, math.sin(a) * 90 - 30, c));
    }
  }

  void _updateSparks(double dt) {
    for (final s in sparks) {
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.vy += 300 * dt;
      s.life -= dt;
    }
    sparks.removeWhere((s) => s.life <= 0);
  }

  void _pushHud() {
    final next = HudState(
      timeSec: sim.timeLeft.ceil(),
      score: sim.score,
      multiplier: sim.multiplier,
      energy: (sim.energy / 100 * 50).round() / 50,
      packages: sim.packages,
      packagesTotal: level.packages.length,
      lives: sim.lives,
      status: sim.status,
    );
    if (hud.value != next) hud.value = next;
  }

  @override
  void onRemove() {
    _disposed = true;
    sparks.clear(); // hud notifier is left to GC: UI listeners detach on their own
    super.onRemove();
  }
}
