# Changelog
Format: Keep a Changelog; versioning: Semantic Versioning (MAJOR.MINOR.PATCH+BUILD, `version:` in pubspec.yaml).
Rule: every Play upload must raise the +BUILD number (versionCode). New levels = MINOR, fixes = PATCH, save-format breaks = MAJOR (+ migration in ProgressData.decode).

## [1.0.0+1] - 2026-12-19
### Added
- 99 verified levels (4 difficulty tiers, boss every 10 levels + finale), 3-star rating, local progress.
- Run / Jump / Slide / Dash, drones, packages, neon coins, checkpoints, combo, timer, energy bar.
- AdMob (banner / interstitial / rewarded) behind `AdService`, UMP consent, test IDs by default.
- Arabic (RTL) + English with live switching.
