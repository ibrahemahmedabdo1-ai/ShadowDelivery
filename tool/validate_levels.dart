// Validates assets/levels/levels_99.json: structure + bot playthrough of all 99 levels.
// Usage: dart run tool/validate_levels.dart   (exit code 1 on any problem)
import 'dart:convert';
import 'dart:io';

import '../lib/logic/bot.dart';
import '../lib/logic/level_model.dart';
import '../lib/logic/level_validator.dart';

void main() {
  final j = jsonDecode(File('assets/levels/levels_99.json').readAsStringSync()) as Map<String, dynamic>;
  final levels = (j['levels'] as List).map((e) => LevelConfig.fromJson((e as Map).cast<String, Object?>())).toList();
  final problems = [...validateCollection(levels), for (final l in levels) ...botTimingProblems(l)];
  if (problems.isNotEmpty) {
    stderr.writeln(problems.take(30).join('\n'));
    exit(1);
  }
  stdout.writeln('OK: ${levels.length} levels valid and beatable (9 timing offsets each).');
}
