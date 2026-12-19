import 'level_model.dart';

/// Score multiplier shown as "COMBO xN": x1 .. x8, +1 every 5 chained pickups.
int comboMultiplier(int combo) => 1 + (combo ~/ 5).clamp(0, 7);

int coinPoints(int combo) => 10 * comboMultiplier(combo);
int packagePoints(int combo) => 100 * comboMultiplier(combo);
int timeBonus(double timeLeft) => (timeLeft * 5).floor();

/// 1 star = finished, 2 = all packages, 3 = all packages + no falls + >=15% time left.
int starsFor({
  required LevelConfig level,
  required int packages,
  required int falls,
  required double timeLeft,
}) {
  var stars = 1;
  if (packages >= level.packages.length) {
    stars = 2;
    if (falls == 0 && timeLeft >= 0.15 * level.timeLimit) stars = 3;
  }
  return stars;
}
