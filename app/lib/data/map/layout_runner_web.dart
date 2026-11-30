import 'package:vesper_core/vesper_core.dart';

import 'chunked_layout.dart';

/// The web has no `dart:isolate` (and WebAssembly builds cannot import it), so the layout runs on
/// the main thread in slices of about 4 ms with the event loop free in between.
Future<AstralLayoutResult> runLayoutOffThread(AstralLayoutInput input) => runLayoutInSlices(input);
