import 'package:flutter/foundation.dart' show ValueListenable;

import 'capture_services.dart';

export 'web_input_bridge_stub.dart'
    if (dart.library.js_interop) 'web_input_bridge_web.dart'
    show createWebInputBridge;

/// Browser paste and drag-and-drop for the capture surface (spec 02 task 2.3).
///
/// Implemented with plain `package:web` DOM listeners (`paste`, `dragover`, `drop`),
/// not `super_clipboard` or `desktop_drop`: those need native extension builds that
/// break on Windows and WASM. Text paste is never intercepted, so the text field keeps
/// working natively. On every non-web platform the bridge does nothing.
abstract class WebInputBridge {
  /// True while files are being dragged over the page.
  ValueListenable<bool> get dragging;

  /// Starts listening. [onFiles] receives pasted images and dropped images or PDFs.
  void attach(void Function(List<PickedFile> files) onFiles);

  void detach();
}
