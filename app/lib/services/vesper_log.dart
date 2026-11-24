import 'package:flutter/foundation.dart';

/// The one logging entry point. Silent in release builds; there is no `print` in app
/// code.
void vesperLog(String message) {
  if (!kReleaseMode) debugPrint('[vesper] $message');
}
