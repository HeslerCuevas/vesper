import 'dart:io';
import 'dart:math';

import 'package:kiri_check/kiri_check.dart';

/// Applies the shared PBT settings.
///
/// - `KIRI_RUNS`: examples per property (default 100 locally; CI sets 300).
/// - `KIRI_SEED`: fixed seed to reproduce a failure. Without it each run draws a
///   fresh seed, because kiri_check's default seed is constant and would replay
///   the same examples forever. Failing properties report the seed they used.
void configurePbt() {
  KiriCheck.maxExamples = int.tryParse(Platform.environment['KIRI_RUNS'] ?? '') ?? 100;
  final seed =
      int.tryParse(Platform.environment['KIRI_SEED'] ?? '') ?? Random().nextInt(0x7fffffff);
  KiriCheck.seed = seed;
  stdout.writeln('kiri_check seed: $seed (set KIRI_SEED=$seed to reproduce)');
}
