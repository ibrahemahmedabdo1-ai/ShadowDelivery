import '../logic/sim.dart';

class HudState {
  const HudState({
    required this.timeSec,
    required this.score,
    required this.multiplier,
    required this.energy,
    required this.packages,
    required this.packagesTotal,
    required this.lives,
    required this.status,
  });

  static const initial = HudState(
      timeSec: 0, score: 0, multiplier: 1, energy: 1, packages: 0, packagesTotal: 0, lives: 3, status: SimStatus.playing);

  final int timeSec, score, multiplier, packages, packagesTotal, lives;
  final double energy; // 0..1 quantised
  final SimStatus status;

  @override
  bool operator ==(Object other) =>
      other is HudState &&
      other.timeSec == timeSec &&
      other.score == score &&
      other.multiplier == multiplier &&
      other.energy == energy &&
      other.packages == packages &&
      other.packagesTotal == packagesTotal &&
      other.lives == lives &&
      other.status == status;

  @override
  int get hashCode => Object.hash(timeSec, score, multiplier, energy, packages, packagesTotal, lives, status);
}
