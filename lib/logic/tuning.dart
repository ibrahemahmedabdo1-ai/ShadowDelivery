/// Single source of truth for all gameplay constants (logical units, view height = 360).
class Tuning {
  Tuning._();
  static const double viewH = 360;
  static const double baseY = 260; // surface y of a platform with height 0
  static const double killY = 340;
  static const double playerScreenX = 150;
  static const double playerW = 34;
  static const double standH = 64;
  static const double slideH = 32;
  static const double hitInset = 4; // forgiveness inset on the player hitbox
  static const double gravity = 1900;
  static const double jumpV = 640;
  static const double coyote = 0.08;
  static const double jumpBuffer = 0.10;
  static const double slideTime = 0.6;
  static const double dashTime = 0.45;
  static const double dashMul = 1.8;
  static const double dashCost = 40;
  static const double energyRegen = 12;
  static const double dashGravityScale = 0.7;
  static const double droneClearance = 44; // drone bottom above platform surface
  static const double droneW = 48;
  static const double droneH = 26;
  static const double coinSize = 22;
  static const double packageSize = 26;
  static const double respawnPenalty = 3;
  static const double invuln = 1.5;
  static const int lives = 3;
  static const double fixedStep = 1 / 120;
  static const double comboWindow = 2.0;
  static const double startX = 60;
  static const double maxPlatformH = 70;

  /// Horizontal air distance of a plain jump on flat ground at [speed].
  static double airDistance(double speed) => speed * 2 * jumpV / gravity;
}
