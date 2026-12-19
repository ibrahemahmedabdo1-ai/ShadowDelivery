import 'dart:convert';
import 'dart:io';

import 'package:shadow_delivery/logic/level_model.dart';

List<LevelConfig> loadLevels() {
  final raw = File('assets/levels/levels_99.json').readAsStringSync();
  final j = jsonDecode(raw) as Map<String, dynamic>;
  return (j['levels'] as List).map((e) => LevelConfig.fromJson((e as Map).cast<String, Object?>())).toList();
}

/// Tiny hand-built level: one long start platform, optional extras.
LevelConfig tiny({
  List<PlatformSpec>? platforms,
  List<DroneSpec> drones = const [],
  List<PickupSpec> coins = const [],
  List<PickupSpec> packages = const [],
  List<double> checkpoints = const [],
  double finishX = 1500,
  double speed = 250,
  double timeLimit = 60,
}) {
  return LevelConfig(
    id: 1, tier: 1, seed: 1, boss: false, speed: speed, timeLimit: timeLimit, finishX: finishX,
    platforms: platforms ?? const [PlatformSpec(0, 2000, 0)],
    coins: coins, packages: packages, drones: drones, checkpoints: checkpoints,
  );
}
