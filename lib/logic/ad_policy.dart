/// Pure interstitial pacing: every [everyNLevels] completed levels AND at least
/// [minGap] since the last interstitial. Never shown mid-run (only after completion).
class InterstitialPolicy {
  InterstitialPolicy({this.everyNLevels = 3, this.minGap = const Duration(seconds: 90), DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final int everyNLevels;
  final Duration minGap;
  final DateTime Function() _clock;
  int _count = 0;
  DateTime? _last;

  /// Call when a level is completed; returns true if an interstitial may be shown now.
  bool onLevelCompleted() {
    _count++;
    final cooled = _last == null || _clock().difference(_last!) >= minGap;
    return _count >= everyNLevels && cooled;
  }

  void markShown() {
    _count = 0;
    _last = _clock();
  }
}
