import 'dart:isolate';

import 'package:vesper_core/vesper_core.dart';

/// Phones and desktops: the whole layout runs in a worker isolate, off the UI thread.
Future<AstralLayoutResult> runLayoutOffThread(AstralLayoutInput input) =>
    Isolate.run(() => AstralLayout.compute(input));
