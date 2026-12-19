import 'tuning.dart';

class PlatformSpec {
  const PlatformSpec(this.x, this.w, this.h);
  final double x, w, h; // h = height above baseline
  double get right => x + w;
  double get surfaceY => Tuning.baseY - h;
  List<double> toJson() => [x, w, h];
  factory PlatformSpec.fromJson(Object? j) {
    final l = _nums(j, 3, 'platform');
    return PlatformSpec(l[0], l[1], l[2]);
  }
}

class DroneSpec {
  const DroneSpec(this.x, this.platformH);
  final double x, platformH;
  double get right => x + Tuning.droneW;
  double get bottomY => Tuning.baseY - platformH - Tuning.droneClearance;
  double get topY => bottomY - Tuning.droneH;
  List<double> toJson() => [x, platformH];
  factory DroneSpec.fromJson(Object? j) {
    final l = _nums(j, 2, 'drone');
    return DroneSpec(l[0], l[1]);
  }
}

class PickupSpec {
  const PickupSpec(this.x, this.y);
  final double x, y; // center, absolute logical coords
  List<double> toJson() => [x, y];
  factory PickupSpec.fromJson(Object? j) {
    final l = _nums(j, 2, 'pickup');
    return PickupSpec(l[0], l[1]);
  }
}

class LevelConfig {
  const LevelConfig({
    required this.id,
    required this.tier,
    required this.seed,
    required this.boss,
    required this.speed,
    required this.timeLimit,
    required this.finishX,
    required this.platforms,
    required this.coins,
    required this.packages,
    required this.drones,
    required this.checkpoints,
  });

  final int id, tier, seed;
  final bool boss;
  final double speed, timeLimit, finishX;
  final List<PlatformSpec> platforms;
  final List<PickupSpec> coins, packages;
  final List<DroneSpec> drones;
  final List<double> checkpoints;

  Map<String, Object?> toJson() => {
        'id': id,
        'tier': tier,
        'seed': seed,
        'boss': boss,
        'speed': speed,
        'timeLimit': timeLimit,
        'finishX': finishX,
        'platforms': platforms.map((e) => e.toJson()).toList(),
        'coins': coins.map((e) => e.toJson()).toList(),
        'packages': packages.map((e) => e.toJson()).toList(),
        'drones': drones.map((e) => e.toJson()).toList(),
        'checkpoints': checkpoints,
      };

  factory LevelConfig.fromJson(Map<String, Object?> j) {
    List<T> list<T>(String k, T Function(Object?) f) {
      final v = j[k];
      if (v is! List) throw FormatException('level field "$k" missing');
      return v.map(f).toList(growable: false);
    }

    num n(String k) {
      final v = j[k];
      if (v is! num) throw FormatException('level field "$k" missing');
      return v;
    }

    return LevelConfig(
      id: n('id').toInt(),
      tier: n('tier').toInt(),
      seed: n('seed').toInt(),
      boss: j['boss'] == true,
      speed: n('speed').toDouble(),
      timeLimit: n('timeLimit').toDouble(),
      finishX: n('finishX').toDouble(),
      platforms: list('platforms', PlatformSpec.fromJson),
      coins: list('coins', PickupSpec.fromJson),
      packages: list('packages', PickupSpec.fromJson),
      drones: list('drones', DroneSpec.fromJson),
      checkpoints: list('checkpoints', (e) {
        if (e is! num) throw const FormatException('bad checkpoint');
        return e.toDouble();
      }),
    );
  }
}

List<double> _nums(Object? j, int len, String what) {
  if (j is! List || j.length != len || j.any((e) => e is! num)) {
    throw FormatException('bad $what entry: $j');
  }
  return j.map((e) => (e as num).toDouble()).toList();
}
