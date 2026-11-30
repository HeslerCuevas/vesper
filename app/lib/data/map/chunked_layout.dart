import 'dart:async';

import 'package:vesper_core/vesper_core.dart';

/// Runs the Astral Sea layout in slices of about [budget] with a pause between them, so the UI
/// thread stays free to draw frames. This is how the web build (no isolates) computes the map;
/// tests use it too, since it needs no platform support.
///
/// [pause] is the gap between two slices. The default lets the event loop run, which is what lets
/// the browser draw a frame.
Future<AstralLayoutResult> runLayoutInSlices(
  AstralLayoutInput input, {
  Duration budget = const Duration(milliseconds: 4),
  Future<void> Function()? pause,
}) async {
  final job = AstralLayout.start(input);
  final wait = pause ?? () => Future<void>.delayed(Duration.zero);
  while (!job.run(budget)) {
    await wait();
  }
  return job.result;
}
