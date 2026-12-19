import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadow_delivery/game/shadow_game.dart';

import 'helpers.dart';

void main() {
  testWidgets('FlameGame survives pause / resume / restart / dispose', (tester) async {
    var game = ShadowGame(level: loadLevels().first);
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(width: 800, height: 360, child: GameWidget<ShadowGame>(key: const ValueKey(0), game: game)),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    game.pauseEngine();
    await tester.pump(const Duration(milliseconds: 200));
    game.resumeEngine();
    game.jump();
    await tester.pump(const Duration(milliseconds: 200));
    // restart = brand-new game instance under a new key
    game = ShadowGame(level: loadLevels()[9]);
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(width: 800, height: 360, child: GameWidget<ShadowGame>(key: const ValueKey(1), game: game)),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    // dispose
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
