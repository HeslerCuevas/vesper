import 'package:vesper_core/vesper_core.dart';

import '../../services/vesper_log.dart';
import 'layout_runner_io.dart' if (dart.library.js_interop) 'layout_runner_web.dart' as platform;

/// Computes an Astral Sea layout away from the frames being drawn (spec 04, task 9.1,
/// Requirement 11.5): a worker isolate where there are isolates, 4 ms slices where there are not.
///
/// A worker that fails (an isolate that cannot start, an unexpected input) is never an error the
/// user sees: the map falls back to the plain grid of constellations.
abstract class LayoutRunner {
  Future<AstralLayoutResult> run(AstralLayoutInput input);
}

class PlatformLayoutRunner implements LayoutRunner {
  /// [worker] stands in for the platform's worker; tests use it to make the worker fail.
  const PlatformLayoutRunner({this.worker});

  final Future<AstralLayoutResult> Function(AstralLayoutInput input)? worker;

  @override
  Future<AstralLayoutResult> run(AstralLayoutInput input) async {
    try {
      return await (worker ?? platform.runLayoutOffThread)(input);
    } on Object catch (error, stack) {
      vesperLog('Constellations layout failed, using the grid: $error\n$stack');
      return AstralLayout.gridFallback(input);
    }
  }
}
