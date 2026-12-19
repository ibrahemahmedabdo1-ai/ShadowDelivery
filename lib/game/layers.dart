import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../logic/level_model.dart';
import '../logic/tuning.dart';
import 'shadow_game.dart';

const _cyan = Color(0xFF2EF2E0);
const _violet = Color(0xFF8B5CF6);
const _blue = Color(0xFF3B82F6);

int _hash(int a, int b) => ((a * 73856093) ^ (b * 19349663)) & 0x7fffffff;

/// Base class: draws in logical units (view height = 360) scaled to the screen.
abstract class ScaledLayer extends Component with HasGameReference<ShadowGame> {
  ScaledLayer(int prio) : super(priority: prio);

  void draw(Canvas c, double w, double h);

  @override
  void render(Canvas canvas) {
    canvas.save();
    canvas.scale(game.scale);
    draw(canvas, game.viewW, Tuning.viewH);
    canvas.restore();
  }
}

class SkyLayer extends ScaledLayer {
  SkyLayer() : super(0);
  final Paint _p = Paint();
  final Paint _glow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
  final List<Offset> _stars = () {
    final r = math.Random(5);
    return List.generate(60, (_) => Offset(r.nextDouble(), r.nextDouble() * 0.6));
  }();

  @override
  void draw(Canvas c, double w, double h) {
    _p.shader = Gradient.linear(Offset.zero, Offset(0, h), const [
      Color(0xFF0B1030),
      Color(0xFF1B1A4A),
      Color(0xFF3B2A6B),
    ], const [0, 0.6, 1]);
    c.drawRect(Rect.fromLTWH(0, 0, w, h), _p);
    _p.shader = null;
    _p.color = const Color(0xAAFFFFFF);
    for (final s in _stars) {
      c.drawCircle(Offset(s.dx * w, s.dy * h), 0.8, _p);
    }
    final moon = Offset(w * 0.78, 70);
    _glow.color = const Color(0x55B6E4FF);
    c.drawCircle(moon, 34, _glow);
    _p.color = const Color(0xFFDDF3FF);
    c.drawCircle(moon, 20, _p);
    _p.color = const Color(0x33648FB0);
    c.drawCircle(moon.translate(-6, -3), 5, _p);
    c.drawCircle(moon.translate(6, 7), 3.5, _p);
  }
}

class _Bld {
  _Bld(this.x, this.w, this.h, this.wins, this.sign);
  final double x, w, h;
  final List<Offset> wins;
  final Color? sign;
}

/// Parallax skyline tile that repeats horizontally.
class SkylineLayer extends ScaledLayer {
  SkylineLayer({
    required int priority,
    required this.factor,
    required this.baseY,
    required double minH,
    required double maxH,
    required double minW,
    required double maxW,
    required this.fill,
    required this.windows,
    required int seed,
  }) : super(priority) {
    final r = math.Random(seed);
    var x = 0.0;
    while (x < 1600) {
      final w = minW + r.nextDouble() * (maxW - minW);
      final h = minH + r.nextDouble() * (maxH - minH);
      final wins = <Offset>[];
      if (windows) {
        for (var wy = 10.0; wy < h - 6; wy += 11) {
          for (var wx = 5.0; wx < w - 6; wx += 9) {
            if (r.nextDouble() < 0.28) wins.add(Offset(wx, wy));
          }
        }
      }
      final sign = (windows && r.nextDouble() < 0.18) ? [_cyan, _violet, const Color(0xFFFF4D8D)][r.nextInt(3)] : null;
      _b.add(_Bld(x, w, h, wins, sign));
      x += w + r.nextDouble() * 6;
    }
    _period = x;
  }

  final double factor, baseY;
  final Color fill;
  final bool windows;
  final List<_Bld> _b = [];
  late final double _period;
  final Paint _p = Paint();
  final Paint _glow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

  @override
  void draw(Canvas c, double w, double h) {
    final off = (game.cameraX * factor) % _period;
    for (var tile = -1; tile <= (w / _period).ceil() + 1; tile++) {
      final base = tile * _period - off;
      for (final b in _b) {
        final x = base + b.x;
        if (x > w + 10 || x + b.w < -10) continue;
        final top = baseY - b.h;
        _p.color = fill;
        c.drawRect(Rect.fromLTWH(x, top, b.w, b.h + 80), _p);
        if (windows) {
          _p.color = const Color(0xAAFFB45A);
          for (final o in b.wins) {
            c.drawRect(Rect.fromLTWH(x + o.dx, top + o.dy, 4, 5), _p);
          }
          final s = b.sign;
          if (s != null) {
            _glow.color = s.withAlpha(150);
            c.drawRect(Rect.fromLTWH(x + b.w - 8, top + 14, 4, 30), _glow);
            _p.color = s;
            c.drawRect(Rect.fromLTWH(x + b.w - 8, top + 14, 3, 28), _p);
          }
        }
      }
    }
  }
}

/// Platforms, pickups, drones, checkpoints, finish gate, player, sparks.
class WorldLayer extends ScaledLayer {
  WorldLayer() : super(5);
  final Paint _p = Paint();
  final Paint _stroke = Paint()..style = PaintingStyle.stroke;
  final Paint _glow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

  @override
  void draw(Canvas c, double w, double h) {
    final cam = game.cameraX;
    final t = game.clock;
    final lv = game.level;
    final sim = game.sim;
    c.save();
    c.translate(-cam, 0);

    for (var i = 0; i < lv.platforms.length; i++) {
      final p = lv.platforms[i];
      if (p.right < cam - 40 || p.x > cam + w + 40) continue;
      _platform(c, p, i);
    }
    for (var i = 0; i < lv.checkpoints.length; i++) {
      final x = lv.checkpoints[i];
      if (x < cam - 40 || x > cam + w + 40) continue;
      final p = sim.platformAt(x);
      if (p != null) _checkpoint(c, x, p.surfaceY, i <= sim.checkpointIdx, t);
    }
    if (lv.finishX > cam - 60 && lv.finishX < cam + w + 60) {
      final p = sim.platformAt(lv.finishX);
      if (p != null) _finish(c, lv.finishX, p.surfaceY, t);
    }
    for (var i = 0; i < lv.coins.length; i++) {
      final k = lv.coins[i];
      if (k.x < cam - 20 || k.x > cam + w + 20 || sim.isCoinTaken(i)) continue;
      _coin(c, k.x, k.y + math.sin(t * 3 + i) * 2.5, t, i);
    }
    for (var i = 0; i < lv.packages.length; i++) {
      final k = lv.packages[i];
      if (k.x < cam - 30 || k.x > cam + w + 30 || sim.isPackageTaken(i)) continue;
      _package(c, k.x, k.y + math.sin(t * 2.4 + i) * 3);
    }
    for (final d in lv.drones) {
      if (d.x < cam - 60 || d.x > cam + w + 60) continue;
      _drone(c, d, t);
    }
    _player(c, t);
    for (final s in game.sparks) {
      _p.color = s.color.withAlpha((s.life / 0.5 * 255).clamp(0, 255).toInt());
      c.drawCircle(Offset(s.x, s.y), 2.2, _p);
    }
    if (game.showHitboxes) {
      _stroke
        ..color = const Color(0xFF00FF66)
        ..strokeWidth = 1;
      final b = sim.playerBox();
      c.drawRect(Rect.fromLTRB(b.l, b.t, b.r, b.b), _stroke);
      _stroke.color = const Color(0xFFFF3355);
      for (final d in lv.drones) {
        c.drawRect(Rect.fromLTRB(d.x, d.topY, d.right, d.bottomY), _stroke);
      }
    }
    c.restore();

    if (game.hitFlash > 0) {
      _p.color = Color.fromARGB((game.hitFlash / 0.35 * 90).toInt(), 255, 40, 70);
      c.drawRect(Rect.fromLTWH(0, 0, w, h), _p);
    }
  }

  void _platform(Canvas c, PlatformSpec p, int i) {
    final top = p.surfaceY;
    _p.color = const Color(0xFF0C1224);
    c.drawRect(Rect.fromLTRB(p.x, top, p.right, Tuning.viewH + 60), _p);
    _p.color = const Color(0xFF1B2646);
    c.drawRect(Rect.fromLTRB(p.x - 4, top, p.right + 4, top + 14), _p);
    _p.color = const Color(0xFF131C38);
    c.drawRect(Rect.fromLTRB(p.x - 4, top + 14, p.right + 4, top + 20), _p);
    // lit windows on the building body
    final hv = _hash(i, 7);
    _p.color = const Color(0x88FFB45A);
    for (var y = top + 34; y < Tuning.viewH; y += 30) {
      for (var x = p.x + 18; x < p.right - 18; x += 34) {
        if (_hash((x ~/ 34) + hv, y.toInt() ~/ 30) % 5 == 0) {
          c.drawRect(Rect.fromLTWH(x, y, 10, 13), _p);
        }
      }
    }
    // neon roof edge
    _glow.color = _cyan.withAlpha(110);
    c.drawRect(Rect.fromLTRB(p.x - 4, top - 1, p.right + 4, top + 2), _glow);
    _p.color = _cyan;
    c.drawRect(Rect.fromLTRB(p.x - 4, top - 1, p.right + 4, top + 1.2), _p);
    // decor
    if (p.w > 240 && hv % 4 == 0) _solar(c, p.x + 30 + (hv % 60), top);
    if (hv % 3 == 1) {
      _p.color = const Color(0xFF222E52);
      c.drawRect(Rect.fromLTWH(p.right - 54, top - 16, 34, 16), _p);
      _p.color = const Color(0xFF3A4A7A);
      c.drawRect(Rect.fromLTWH(p.right - 50, top - 12, 26, 3), _p);
    }
    if (hv % 3 == 0 && p.w > 200) {
      final col = [_violet, const Color(0xFFFF4D8D), _blue][hv % 3 == 0 ? (hv ~/ 3) % 3 : 0];
      final sx = p.x + p.w * 0.62;
      _glow.color = col.withAlpha(150);
      c.drawRect(Rect.fromLTWH(sx, top + 26, 12, 46), _glow);
      _p.color = col;
      c.drawRect(Rect.fromLTWH(sx + 2, top + 28, 8, 42), _p);
    }
  }

  void _solar(Canvas c, double x, double top) {
    final path = Path()
      ..moveTo(x, top)
      ..lineTo(x + 14, top - 26)
      ..lineTo(x + 56, top - 26)
      ..lineTo(x + 42, top)
      ..close();
    _p.color = const Color(0xFF16305C);
    c.drawPath(path, _p);
    _stroke
      ..color = const Color(0xFF3B82F6)
      ..strokeWidth = 0.8;
    c.drawPath(path, _stroke);
    c.drawLine(Offset(x + 7, top - 13), Offset(x + 49, top - 13), _stroke);
    c.drawLine(Offset(x + 28, top), Offset(x + 35, top - 26), _stroke);
  }

  void _coin(Canvas c, double x, double y, double t, int i) {
    _glow.color = _cyan.withAlpha(120);
    c.drawCircle(Offset(x, y), 11, _glow);
    _p.color = const Color(0xFF0A2A3A);
    c.drawCircle(Offset(x, y), 10, _p);
    _stroke
      ..color = _cyan
      ..strokeWidth = 1.8;
    c.drawCircle(Offset(x, y), 10, _stroke);
    final bolt = Path()
      ..moveTo(x + 1.5, y - 6)
      ..lineTo(x - 3.5, y + 0.5)
      ..lineTo(x - 0.3, y + 0.5)
      ..lineTo(x - 1.5, y + 6)
      ..lineTo(x + 3.5, y - 0.8)
      ..lineTo(x + 0.3, y - 0.8)
      ..close();
    _p.color = _cyan;
    c.drawPath(bolt, _p);
  }

  void _package(Canvas c, double x, double y) {
    const s = Tuning.packageSize;
    _glow.color = _cyan.withAlpha(90);
    c.drawRect(Rect.fromCenter(center: Offset(x, y), width: s + 4, height: s + 4), _glow);
    final front = Rect.fromLTWH(x - s / 2, y - s / 2 + 4, s - 6, s - 6);
    _p.color = const Color(0xFF123A4A);
    c.drawRect(front, _p);
    final top = Path()
      ..moveTo(front.left, front.top)
      ..lineTo(front.left + 6, front.top - 6)
      ..lineTo(front.right + 6, front.top - 6)
      ..lineTo(front.right, front.top)
      ..close();
    _p.color = const Color(0xFF1B5F73);
    c.drawPath(top, _p);
    final side = Path()
      ..moveTo(front.right, front.top)
      ..lineTo(front.right + 6, front.top - 6)
      ..lineTo(front.right + 6, front.bottom - 6)
      ..lineTo(front.right, front.bottom)
      ..close();
    _p.color = const Color(0xFF0E2F3B);
    c.drawPath(side, _p);
    _stroke
      ..color = _cyan
      ..strokeWidth = 1.2;
    c.drawRect(front, _stroke);
    c.drawLine(Offset(front.center.dx, front.top), Offset(front.center.dx, front.bottom), _stroke);
  }

  void _drone(Canvas c, DroneSpec d, double t) {
    final x = d.x, y = d.topY;
    _p.color = const Color(0xFF2A3558);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 13, y + 8, 22, 12), const Radius.circular(5)), _p);
    _stroke
      ..color = const Color(0xFF55618F)
      ..strokeWidth = 2;
    c.drawLine(Offset(x + 14, y + 10), Offset(x + 3, y + 6), _stroke);
    c.drawLine(Offset(x + 34, y + 10), Offset(x + 45, y + 6), _stroke);
    final flick = 0.55 + 0.45 * math.sin(t * 60).abs();
    _p.color = const Color(0x88CFE8FF);
    c.drawOval(Rect.fromCenter(center: Offset(x + 3, y + 5), width: 18 * flick, height: 4), _p);
    c.drawOval(Rect.fromCenter(center: Offset(x + 45, y + 5), width: 18 * flick, height: 4), _p);
    final blink = (t * 3).floor().isEven;
    _p.color = blink ? const Color(0xFFFF3355) : const Color(0xFF661020);
    c.drawCircle(Offset(x + 24, y + 22), 2.5, _p);
    _p.color = _cyan;
    c.drawCircle(Offset(x + 24, y + 15), 2.2, _p);
  }

  void _checkpoint(Canvas c, double x, double surface, bool active, double t) {
    _stroke
      ..color = const Color(0xFF9AA6C8)
      ..strokeWidth = 2;
    c.drawLine(Offset(x, surface), Offset(x, surface - 50), _stroke);
    final wave = math.sin(t * 5) * 2;
    final flag = Path()
      ..moveTo(x, surface - 50)
      ..lineTo(x + 24, surface - 42 + wave)
      ..lineTo(x, surface - 32)
      ..close();
    if (active) {
      _glow.color = _cyan.withAlpha(140);
      c.drawPath(flag, _glow);
    }
    _p.color = active ? _cyan : const Color(0xFF356069);
    c.drawPath(flag, _p);
    _p.color = const Color(0xFF3A4366);
    c.drawRect(Rect.fromLTWH(x - 8, surface - 4, 16, 4), _p);
  }

  void _finish(Canvas c, double x, double surface, double t) {
    final col = Color.lerp(_cyan, _violet, (math.sin(t * 3) + 1) / 2)!;
    _glow.color = col.withAlpha(140);
    c.drawRect(Rect.fromLTWH(x - 40, surface - 96, 80, 6), _glow);
    _p.color = col;
    c.drawRect(Rect.fromLTWH(x - 40, surface - 96, 80, 4), _p);
    c.drawRect(Rect.fromLTWH(x - 40, surface - 96, 4, 96), _p);
    c.drawRect(Rect.fromLTWH(x + 36, surface - 96, 4, 96), _p);
    _p.color = col.withAlpha(40);
    c.drawRect(Rect.fromLTWH(x - 36, surface - 92, 72, 92), _p);
  }

  void _player(Canvas c, double t) {
    final s = game.sim;
    if (s.invulnT > 0 && (s.invulnT * 12).floor().isOdd) return;
    final x = s.px, feet = s.feetY;
    if (s.dashing) {
      for (var k = 3; k >= 1; k--) {
        c.save();
        c.translate(-k * 16.0, 0);
        _ninja(c, x, feet, t, alpha: 60, lean: 0.18, glowOnly: true);
        c.restore();
      }
      _stroke
        ..color = _cyan.withAlpha(150)
        ..strokeWidth = 1.5;
      for (var k = 0; k < 5; k++) {
        final y = feet - 12 - k * 10.0;
        c.drawLine(Offset(x - 26 - k * 4, y), Offset(x - 70 - (k % 2) * 20, y), _stroke);
      }
    }
    _ninja(c, x, feet, t, alpha: 255, lean: s.dashing ? 0.18 : 0, glowOnly: false);
  }

  void _ninja(Canvas c, double x, double feet, double t, {required int alpha, required double lean, required bool glowOnly}) {
    final s = game.sim;
    final suit = glowOnly ? _cyan.withAlpha(alpha) : const Color(0xFF0A0F1C);
    final accent = _cyan.withAlpha(alpha);
    final bag = const Color(0xFF14B8A6).withAlpha(alpha);
    c.save();
    c.translate(x, feet);
    c.rotate(lean);
    _stroke
      ..strokeCap = StrokeCap.round
      ..color = suit
      ..strokeWidth = 6;
    _p.color = suit;
    if (s.sliding) {
      _glow.color = bag.withAlpha(110);
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-34, -22, 16, 16), const Radius.circular(3)), _glow);
      _p.color = bag;
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-34, -22, 16, 16), const Radius.circular(3)), _p);
      _p.color = suit;
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-20, -16, 30, 12), const Radius.circular(5)), _p);
      c.drawCircle(const Offset(-18, -14), 7, _p);
      c.drawLine(const Offset(8, -9), const Offset(30, -4), _stroke);
      _p.color = accent;
      c.drawRect(const Rect.fromLTWH(-17, -17, 6, 2), _p);
    } else {
      final air = !s.grounded;
      final ph = t * 16;
      final swing = air ? 0.0 : math.sin(ph);
      // backpack
      _glow.color = bag.withAlpha(110);
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-22, -46, 13, 20), const Radius.circular(3)), _glow);
      _p.color = bag;
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-22, -46, 13, 20), const Radius.circular(3)), _p);
      // legs
      _stroke.color = suit;
      if (air) {
        c.drawLine(const Offset(0, -22), const Offset(10, -10), _stroke);
        c.drawLine(const Offset(0, -22), const Offset(-8, -8), _stroke);
      } else {
        c.drawLine(const Offset(0, -22), Offset(13 * swing, -3 - 4 * math.max(0, math.cos(ph))), _stroke);
        c.drawLine(const Offset(0, -22), Offset(-13 * swing, -3 - 4 * math.max(0, -math.cos(ph))), _stroke);
      }
      // torso + head
      _p.color = suit;
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-9, -47, 18, 26), const Radius.circular(6)), _p);
      c.drawCircle(const Offset(2, -55), 8, _p);
      _p.color = accent;
      c.drawRect(const Rect.fromLTWH(3, -57, 8, 2.4), _p);
      // arms
      _stroke.color = suit;
      if (air) {
        c.drawLine(const Offset(2, -42), const Offset(14, -50), _stroke);
      } else {
        c.drawLine(const Offset(2, -42), Offset(8 - 10 * swing, -30), _stroke);
      }
      // scarf
      _stroke
        ..color = accent
        ..strokeWidth = 3;
      c.drawLine(const Offset(-4, -52), Offset(-22, -50 + math.sin(t * 20) * 3), _stroke);
    }
    c.restore();
  }
}

class RainLayer extends ScaledLayer {
  RainLayer() : super(20);
  final Paint _p = Paint()
    ..color = const Color(0x2290C8FF)
    ..strokeWidth = 1;

  @override
  void draw(Canvas c, double w, double h) {
    final t = game.clock;
    for (var i = 0; i < 70; i++) {
      final x = (i * 53.7 + t * 60) % w;
      final y = (i * 91.3 + t * 420) % h;
      c.drawLine(Offset(x, y), Offset(x - 3, y + 12), _p);
    }
  }
}
