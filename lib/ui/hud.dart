import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../game/hud_state.dart';
import '../game/shadow_game.dart';
import 'widgets.dart';

/// HUD kept LTR in both languages so it matches the reference layout.
class HudLayer extends StatelessWidget {
  const HudLayer({super.key, required this.game, required this.title, required this.onPause});
  final ShadowGame game;
  final String title;
  final VoidCallback onPause;

  static String _fmt(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ValueListenableBuilder<HudState>(
        valueListenable: game.hud,
        builder: (context, h, _) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GlassPanel(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.bolt_rounded, color: kCyan, size: 22),
                          const SizedBox(width: 6),
                          SizedBox(
                            width: 130,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: h.energy,
                                minHeight: 10,
                                backgroundColor: const Color(0x33FFFFFF),
                                valueColor: const AlwaysStoppedAnimation(kCyan),
                              ),
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 6),
                      GlassPanel(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.inventory_2_outlined, color: kCyan, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            '${h.packages.toString().padLeft(2, '0')} / ${h.packagesTotal.toString().padLeft(2, '0')}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                          const SizedBox(width: 10),
                          for (var i = 0; i < 3; i++)
                            Icon(Icons.favorite, size: 14, color: i < h.lives ? const Color(0xFFFF4D8D) : const Color(0x44FFFFFF)),
                        ]),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Column(children: [
                    Text(title, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12, letterSpacing: 1)),
                    const SizedBox(height: 2),
                    GlassPanel(
                      glow: kViolet,
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
                      child: Text(_fmt(h.timeSec),
                          style: TextStyle(
                              color: h.timeSec <= 10 ? const Color(0xFFFF5577) : Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 26,
                              fontFeatures: const [FontFeature.tabularFigures()])),
                    ),
                  ]),
                  const Spacer(),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    GlassPanel(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
                        Text('${h.score}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22)),
                        Text('COMBO x${h.multiplier}',
                            style: const TextStyle(color: Color(0xFFFFC857), fontWeight: FontWeight.w700, fontSize: 12)),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: onPause,
                      child: const GlassPanel(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.pause_rounded, color: kCyan, size: 26),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class RoundControl extends StatelessWidget {
  const RoundControl({super.key, required this.icon, required this.onDown, this.color = kCyan});
  final IconData icon;
  final VoidCallback onDown;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => onDown(),
      child: Container(
        width: 78,
        height: 78,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x55101830),
          border: Border.all(color: color, width: 2),
          boxShadow: [BoxShadow(color: color.withAlpha(110), blurRadius: 16)],
        ),
        child: Icon(icon, color: color, size: 38),
      ),
    );
  }
}
