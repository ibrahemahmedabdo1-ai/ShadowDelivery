import 'dart:convert';

/// Pure progress model (stars, best score, unlocked levels). Persisted as JSON.
class ProgressData {
  ProgressData({Map<int, int>? stars, Map<int, int>? best, this.highestUnlocked = 1})
      : stars = stars ?? {},
        best = best ?? {};

  final Map<int, int> stars;
  final Map<int, int> best;
  int highestUnlocked;

  bool isUnlocked(int id) => id <= highestUnlocked;
  int starsFor(int id) => stars[id] ?? 0;
  int bestFor(int id) => best[id] ?? 0;
  int get totalStars => stars.values.fold(0, (a, b) => a + b);

  /// Keeps the best stars/score and unlocks the next level.
  void record(int id, int starCount, int score, {int maxLevel = 99}) {
    if (starCount > starsFor(id)) stars[id] = starCount.clamp(0, 3);
    if (score > bestFor(id)) best[id] = score;
    if (id + 1 > highestUnlocked && id + 1 <= maxLevel) highestUnlocked = id + 1;
  }

  String encode() => jsonEncode({
        'u': highestUnlocked,
        's': stars.map((k, v) => MapEntry('$k', v)),
        'b': best.map((k, v) => MapEntry('$k', v)),
      });

  /// Tolerant decoder: corrupt data yields a fresh profile instead of a crash.
  factory ProgressData.decode(String? raw) {
    if (raw == null || raw.isEmpty) return ProgressData();
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      Map<int, int> read(Object? o) => {
            for (final e in (o as Map<String, dynamic>? ?? {}).entries)
              if (int.tryParse(e.key) != null && e.value is int) int.parse(e.key): e.value as int
          };
      final u = m['u'];
      return ProgressData(stars: read(m['s']), best: read(m['b']), highestUnlocked: u is int && u >= 1 ? u : 1);
    } catch (_) {
      return ProgressData();
    }
  }
}
