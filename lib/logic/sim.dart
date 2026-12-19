import 'dart:math' as math;

import 'level_model.dart';
import 'scoring.dart';
import 'tuning.dart';

enum SimEvent { jump, land, coin, package, hit, fall, checkpoint, dash, finish, timeout, gameOver }

enum SimStatus { playing, complete, failed }

enum FailReason { none, timeout, lives }

class Box {
  const Box(this.l, this.t, this.r, this.b);
  final double l, t, r, b;
  bool overlaps(Box o) => l < o.r && r > o.l && t < o.b && b > o.t;
}

/// Deterministic, engine-independent simulation. The Flame game only renders it,
/// which makes every rule unit-testable and lets a bot verify that levels are beatable.
class GameSim {
  GameSim(this.level) {
    reset();
  }

  final LevelConfig level;
  final List<SimEvent> events = [];

  late double px, feetY, vy;
  late bool grounded;
  late double slideT, dashT, energy, timeLeft, invulnT, jumpBuf, coyoteT, comboT;
  late int score, combo, packages, coinsCollected, lives, falls, checkpointIdx;
  late Set<int> _coinsTaken, _packagesTaken;
  late SimStatus status;
  late FailReason failReason;
  bool continueUsed = false;
  int bonus = 0;
  double _acc = 0;

  void reset() {
    px = Tuning.startX;
    feetY = level.platforms.first.surfaceY;
    vy = 0;
    grounded = true;
    slideT = dashT = jumpBuf = coyoteT = comboT = invulnT = 0;
    energy = 100;
    timeLeft = level.timeLimit;
    score = combo = packages = coinsCollected = falls = 0;
    checkpointIdx = -1;
    lives = Tuning.lives;
    _coinsTaken = {};
    _packagesTaken = {};
    status = SimStatus.playing;
    failReason = FailReason.none;
    continueUsed = false;
    bonus = 0;
    _acc = 0;
    events.clear();
  }

  // ---- queries -----------------------------------------------------------
  bool get sliding => slideT > 0 && grounded;
  bool get dashing => dashT > 0;
  int get multiplier => comboMultiplier(combo);
  bool isCoinTaken(int i) => _coinsTaken.contains(i);
  bool isPackageTaken(int i) => _packagesTaken.contains(i);
  double get progress => ((px - Tuning.startX) / (level.finishX - Tuning.startX)).clamp(0.0, 1.0);

  PlatformSpec? platformAt(double x) {
    for (final p in level.platforms) {
      if (x >= p.x && x <= p.right) return p;
    }
    return null;
  }

  PlatformSpec? nextPlatform(PlatformSpec p) {
    final i = level.platforms.indexOf(p);
    return (i >= 0 && i + 1 < level.platforms.length) ? level.platforms[i + 1] : null;
  }

  Box playerBox() {
    final h = sliding ? Tuning.slideH : Tuning.standH;
    const w = Tuning.playerW / 2 - Tuning.hitInset;
    return Box(px - w, feetY - h + Tuning.hitInset, px + w, feetY - Tuning.hitInset);
  }

  Box droneBox(DroneSpec d) => Box(d.x, d.topY, d.right, d.bottomY);

  // ---- input -------------------------------------------------------------
  void jump() => jumpBuf = Tuning.jumpBuffer;

  void slide() {
    if (!grounded) vy = math.max(vy, 760); // fast-fall dive
    slideT = Tuning.slideTime;
  }

  void dash() {
    if (status != SimStatus.playing || dashT > 0 || energy < Tuning.dashCost) return;
    energy -= Tuning.dashCost;
    dashT = Tuning.dashTime;
    events.add(SimEvent.dash);
  }

  /// Rewarded-ad continue: once per run, after failing.
  bool grantContinue() {
    if (status != SimStatus.failed || continueUsed) return false;
    continueUsed = true;
    lives = 1;
    timeLeft = math.max(timeLeft, 0) + 12;
    status = SimStatus.playing;
    failReason = FailReason.none;
    _respawn(penalty: false);
    return true;
  }

  // ---- stepping ----------------------------------------------------------
  /// Advances by [dt] seconds using the fixed internal step (deterministic).
  void advance(double dt) {
    _acc += math.min(dt, 0.1);
    while (_acc >= Tuning.fixedStep && status == SimStatus.playing) {
      tick();
      _acc -= Tuning.fixedStep;
    }
    if (status != SimStatus.playing) _acc = 0;
  }

  void tick() {
    if (status != SimStatus.playing) return;
    const dt = Tuning.fixedStep;
    timeLeft -= dt;
    if (timeLeft <= 0) {
      timeLeft = 0;
      _fail(FailReason.timeout);
      return;
    }
    if (invulnT > 0) invulnT -= dt;
    if (comboT > 0) {
      comboT -= dt;
      if (comboT <= 0) combo = 0;
    }
    if (dashT > 0) {
      dashT -= dt;
    } else {
      energy = math.min(100, energy + Tuning.energyRegen * dt);
    }
    if (slideT > 0) slideT -= dt;
    if (jumpBuf > 0) jumpBuf -= dt;
    if (grounded) {
      coyoteT = Tuning.coyote;
    } else if (coyoteT > 0) {
      coyoteT -= dt;
    }
    if (jumpBuf > 0 && coyoteT > 0) {
      vy = -Tuning.jumpV;
      grounded = false;
      coyoteT = 0;
      jumpBuf = 0;
      slideT = 0;
      events.add(SimEvent.jump);
    }

    final prevFeet = feetY;
    final prevFront = px + Tuning.playerW / 2;
    px += level.speed * (dashT > 0 ? Tuning.dashMul : 1.0) * dt;

    if (grounded) {
      final p = platformAt(px);
      if (p == null || p.surfaceY > feetY + 1) grounded = false;
    }
    if (!grounded) {
      vy += Tuning.gravity * (dashT > 0 ? Tuning.dashGravityScale : 1.0) * dt;
      feetY += vy * dt;
      if (vy >= 0) {
        final p = platformAt(px);
        if (p != null && prevFeet <= p.surfaceY + 1.0 && feetY >= p.surfaceY) {
          feetY = p.surfaceY;
          vy = 0;
          grounded = true;
          events.add(SimEvent.land);
        }
      }
    }

    // Platform wall: front edge entering a platform whose top is above the feet.
    final front = px + Tuning.playerW / 2;
    for (final p in level.platforms) {
      if (p.x > prevFront && p.x <= front && feetY > p.surfaceY + 6) {
        _lose(SimEvent.hit);
        return;
      }
    }
    if (feetY > Tuning.killY) {
      _lose(SimEvent.fall);
      return;
    }

    final box = playerBox();
    if (invulnT <= 0) {
      for (final d in level.drones) {
        if ((d.x - px).abs() < 120 && box.overlaps(droneBox(d))) {
          _lose(SimEvent.hit);
          return;
        }
      }
    }
    _collect(box);

    while (checkpointIdx + 1 < level.checkpoints.length && px >= level.checkpoints[checkpointIdx + 1]) {
      checkpointIdx++;
      events.add(SimEvent.checkpoint);
    }

    if (px >= level.finishX) {
      status = SimStatus.complete;
      bonus = timeBonus(timeLeft);
      score += bonus;
      events.add(SimEvent.finish);
    }
  }

  void _collect(Box box) {
    const c = Tuning.coinSize / 2;
    for (var i = 0; i < level.coins.length; i++) {
      final k = level.coins[i];
      if (k.x < px - 80 || k.x > px + 80 || _coinsTaken.contains(i)) continue;
      if (box.overlaps(Box(k.x - c, k.y - c, k.x + c, k.y + c))) {
        _coinsTaken.add(i);
        coinsCollected++;
        score += coinPoints(combo);
        combo++;
        comboT = Tuning.comboWindow;
        energy = math.min(100, energy + 4);
        events.add(SimEvent.coin);
      }
    }
    const q = Tuning.packageSize / 2;
    for (var i = 0; i < level.packages.length; i++) {
      final k = level.packages[i];
      if (k.x < px - 80 || k.x > px + 80 || _packagesTaken.contains(i)) continue;
      if (box.overlaps(Box(k.x - q, k.y - q, k.x + q, k.y + q))) {
        _packagesTaken.add(i);
        packages++;
        score += packagePoints(combo);
        combo++;
        comboT = Tuning.comboWindow;
        events.add(SimEvent.package);
      }
    }
  }

  void _lose(SimEvent kind) {
    lives--;
    falls++;
    combo = 0;
    events.add(kind);
    if (lives <= 0) {
      _fail(FailReason.lives);
    } else {
      _respawn(penalty: true);
    }
  }

  void _respawn({required bool penalty}) {
    final x = checkpointIdx >= 0 ? level.checkpoints[checkpointIdx] : Tuning.startX;
    final p = platformAt(x) ?? level.platforms.first;
    px = x;
    feetY = p.surfaceY;
    vy = 0;
    grounded = true;
    slideT = dashT = jumpBuf = 0;
    invulnT = Tuning.invuln;
    if (penalty) timeLeft = math.max(0.5, timeLeft - Tuning.respawnPenalty);
  }

  void _fail(FailReason r) {
    status = SimStatus.failed;
    failReason = r;
    events.add(r == FailReason.timeout ? SimEvent.timeout : SimEvent.gameOver);
  }

  int get stars => starsFor(level: level, packages: packages, falls: falls, timeLeft: timeLeft);
}
